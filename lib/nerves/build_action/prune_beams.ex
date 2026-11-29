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

    release.path
    |> Path.join("**/*.beam")
    |> Path.wildcard()
    |> Enum.each(fn path ->
      module = Path.basename(path, ".beam")

      if matches_namespace?(module, prune) and not matches_namespace?(module, keep) do
        File.rm!(path)
      end
    end)

    release
  end

  defp matches_namespace?(module, namespaces) do
    Enum.any?(namespaces, &(module == &1 or String.starts_with?(module, &1 <> ".")))
  end
end
