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

  Pruned modules are also removed from the applications' `.app` files and from
  the release's boot scripts. This keeps releases that boot in embedded mode
  (`-mode embedded` in `vm.args`) from trying to load modules that no longer
  exist. Pruning an application's callback module raises an error since the
  application couldn't start without it.

  When adding the action explicitly:

      {Nerves.BuildAction.PruneBeams, prune: [Mix, MyApp.Build]}

  The action can also be configured using the `:prune_beams` key under the
  `:nerves` application.  Explicit action options override individual application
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
  def post_assemble_steps(%Nerves.BuildPlan{}, %Mix.Release{} = release, opts) do
    default_opts = [prune: [Mix], keep: []]
    app_env = Application.get_env(:nerves, :prune_beams, [])
    merged_opts = default_opts |> Keyword.merge(app_env) |> Keyword.merge(opts)

    prune = Enum.map(merged_opts[:prune], &Atom.to_string/1)
    keep = Enum.map(merged_opts[:keep], &Atom.to_string/1)
    prune? = &(matches_namespace?(&1, prune) and not matches_namespace?(&1, keep))

    app_files = Path.wildcard(Path.join(release.path, "lib/*/ebin/*.app"))
    check_callback_modules!(app_files, prune?)

    pruned =
      release.path
      |> beam_files()
      |> Enum.filter(&prune?.(Path.basename(&1, ".beam")))
      |> Enum.map(fn path ->
        File.rm!(path)
        beam_module(path)
      end)
      |> MapSet.new()

    if MapSet.size(pruned) > 0 do
      Enum.each(app_files, &remove_from_app_file!(&1, pruned))

      boot_scripts = Path.wildcard(Path.join(release.version_path, "*.boot"))
      Enum.each(boot_scripts, &remove_from_boot_script!(&1, pruned))
      check_boot_scripts!(boot_scripts, release.path)
    end

    release
  end

  defp matches_namespace?(module, namespaces) do
    Enum.any?(namespaces, &(module == &1 or String.starts_with?(module, &1 <> ".")))
  end

  defp beam_files(release_path), do: Path.wildcard(Path.join(release_path, "lib/*/ebin/*.beam"))

  defp beam_module(path), do: path |> Path.basename(".beam") |> String.to_atom()

  defp check_callback_modules!(app_files, prune?) do
    for app_file <- app_files,
        {:ok, [{:application, app, props}]} <- [:file.consult(app_file)],
        {module, _args} <- [Keyword.get(props, :mod)],
        prune?.(Atom.to_string(module)) do
      Mix.raise("""
      Nerves.BuildAction.PruneBeams would remove #{inspect(module)}, the
      application callback module for #{inspect(app)}.

      Add it to the `:keep` option. See Nerves.BuildAction.PruneBeams for details.
      """)
    end

    :ok
  end

  defp remove_from_app_file!(app_file, pruned) do
    {:ok, [{:application, app, props}]} = :file.consult(app_file)
    modules = Keyword.get(props, :modules, [])
    kept = Enum.reject(modules, &MapSet.member?(pruned, &1))

    if kept != modules do
      new_props = Keyword.put(props, :modules, kept)
      File.write!(app_file, :io_lib.format("~tp.~n", [{:application, app, new_props}]))
    end
  end

  # Boot scripts are binary encoded `{:script, name, instructions}` tuples. In
  # embedded mode, every module listed in a `:primLoad` instruction gets loaded
  # at boot, so pruned modules need to be removed from them.
  defp remove_from_boot_script!(boot_script, pruned) do
    {:script, name, instructions} = boot_script |> File.read!() |> :erlang.binary_to_term()

    new_instructions =
      Enum.map(instructions, fn
        {:primLoad, modules} -> {:primLoad, Enum.reject(modules, &MapSet.member?(pruned, &1))}
        other -> other
      end)

    File.write!(boot_script, :erlang.term_to_binary({:script, name, new_instructions}))
  end

  defp check_boot_scripts!(boot_scripts, release_path) do
    available = release_path |> beam_files() |> MapSet.new(&beam_module/1)

    for boot_script <- boot_scripts do
      {:script, _name, instructions} = boot_script |> File.read!() |> :erlang.binary_to_term()

      missing =
        for {:primLoad, modules} <- instructions,
            module <- modules,
            not MapSet.member?(available, module),
            do: module

      if missing != [] do
        Mix.raise("""
        #{Path.basename(boot_script)} loads modules that aren't in the release:

          #{Enum.map_join(missing, "\n  ", &inspect/1)}
        """)
      end
    end

    :ok
  end
end
