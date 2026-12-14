# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.BuildAction.PruneBeams do
  @moduledoc """
  Remove BEAM files from the release

  This action allows you to prune compile-time modules from the firmware image.
  While it's preferred to specify `runtime: false` for compile-time
  dependencies, this doesn't work for libraries that provide both run-time and
  compile-time code. This is common for libraries that use
  [`Igniter`](https://hex.pm/packages/igniter).

  By default, this action removes everything in the `Mix` namespace and below.
  This handles the majority of cases.

  Configuration:

  * `:prune` - List of module namespaces to prune. Defaults to `[Mix]`
  * `:keep` - List of namespace exceptions, e.g., `[Mix.KeepAnyway]`. Defaults to `[]`

  Each namespace matches the module itself and its descendants, but not names
  that merely share its prefix. Kept namespaces take precedence over pruned
  namespaces. Set `:prune` to `[]` to disable trimming.

  Pruning happens before release assembly so that the generated boot scripts
  don't try to load missing modules in embedded mode. Application callback
  modules must be kept.

  Add this action explicitly only if your build plan doesn't already include it:

      {Nerves.BuildAction.PruneBeams, prune: [Mix, MyApp.Build]}

  To configure the default action, use the `:prune_beams` key under the
  `:nerves` application. Explicit action options override individual application
  configuration options.

  ```
  config :nerves,
    prune_beams: [
      prune: [Mix],
      keep: [Mix.Tasks.Keeper]
    ]
  ```
  """

  use Nerves.BuildAction

  @impl Nerves.BuildAction
  def pre_assemble_steps(%Nerves.BuildPlan{actions: actions}, %Mix.Release{} = release, opts) do
    if Enum.count(actions, &(&1 == __MODULE__ or match?({__MODULE__, _}, &1))) > 1 do
      Mix.raise(
        "Nerves.BuildAction.PruneBeams can only run once per release. " <>
          "To customize the default action, configure :nerves, :prune_beams instead."
      )
    end

    default_opts = [prune: [Mix], keep: []]
    app_env = Application.get_env(:nerves, :prune_beams, [])
    merged_opts = default_opts |> Keyword.merge(app_env) |> Keyword.merge(opts)

    prune = Enum.map(merged_opts[:prune], &Atom.to_string/1)
    keep = Enum.map(merged_opts[:keep], &Atom.to_string/1)

    if prune == [] do
      release
    else
      prune? = &(matches_namespace?(&1, prune) and not matches_namespace?(&1, keep))
      stage_apps(release, prune?)
    end
  end

  defp stage_apps(release, prune?) do
    # Keep the staged apps available to later steps without packaging them.
    staging_dir = Path.expand(release.path) <> ".prune-beams"
    _ = File.rm_rf!(staging_dir)

    staged =
      for {app, properties} <- release.applications,
          release.erts_source != nil or not properties[:otp_app?],
          updated = stage_app(staging_dir, app, properties, prune?),
          into: %{},
          do: {app, updated}

    # Mix passes OTP app paths to systools explicitly, but systools finds
    # other apps on the code path.
    for {_, properties} <- staged, not properties[:otp_app?] do
      true = Code.prepend_path(Path.join(properties[:path], "ebin"))
    end

    %{release | applications: Map.merge(release.applications, staged)}
  end

  defp stage_app(staging_dir, app, properties, prune?) do
    source = properties[:path]
    source_ebin = Path.join(source, "ebin")
    files = File.ls!(source_ebin)

    kept =
      Enum.reject(files, fn file ->
        Path.extname(file) == ".beam" and prune?.(Path.basename(file, ".beam"))
      end)

    if kept != files do
      app_file = "#{app}.app"
      {:ok, [{:application, ^app, app_spec}]} = :file.consult(Path.join(source_ebin, app_file))

      case app_spec[:mod] do
        {module, _args} ->
          if prune?.(Atom.to_string(module)) do
            Mix.raise(
              "Pruning would remove #{inspect(app)}'s application callback " <>
                "#{inspect(module)}. Add the module to the PruneBeams :keep option."
            )
          end

        _ ->
          :ok
      end

      modules = Enum.reject(app_spec[:modules], &prune?.(Atom.to_string(&1)))
      app_spec = Keyword.put(app_spec, :modules, modules)

      # Keep OTP apps outside the directory Mix maps to $RELEASE_LIB.
      kind = if properties[:otp_app?], do: "otp", else: "apps"
      path = Path.join([staging_dir, kind, Atom.to_string(app)])
      ebin = Path.join(path, "ebin")
      File.mkdir_p!(ebin)

      for file <- kept, file != app_file do
        File.cp!(Path.join(source_ebin, file), Path.join(ebin, file))
      end

      File.write!(
        Path.join(ebin, app_file),
        :io_lib.format("~0tp.", [{:application, app, app_spec}])
      )

      for dir <- ["priv", "include"], target = Path.expand(dir, source), File.exists?(target) do
        File.ln_s!(target, Path.join(path, dir))
      end

      Keyword.merge(properties, path: String.to_charlist(path), modules: modules)
    end
  end

  defp matches_namespace?(module, namespaces) do
    Enum.any?(namespaces, &(module == &1 or String.starts_with?(module, &1 <> ".")))
  end
end
