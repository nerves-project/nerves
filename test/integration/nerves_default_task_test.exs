# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Integration.NervesDefaultTaskTest do
  use ExUnit.Case, async: false

  @moduletag :integration

  @tag :tmp_dir
  @tag timeout: 120_000
  test "mix with no arguments runs the configured default task", %{tmp_dir: tmp_dir} do
    File.write!(Path.join(tmp_dir, "mix.exs"), """
    defmodule DefaultTask.MixProject do
      use Mix.Project

      def project do
        [
          app: :default_task,
          version: "0.1.0",
          archives: [nerves_bootstrap: ">= 0.0.0"],
          aliases: [custom: ["nerves.init", "nerves.info"]],
          deps: [{:nerves, path: #{inspect(File.cwd!())}, runtime: false}]
        ]
      end

      def cli, do: [default_task: "custom"]
    end
    """)

    env = [{"MIX_ENV", "dev"}, {"MIX_TARGET", "host"}]
    {_, 0} = CoverHelper.mix(["deps.get"], cd: tmp_dir, env: env)
    {output, status} = CoverHelper.mix([], cd: tmp_dir, env: env, into: "")

    assert status == 0, output
    assert output =~ "Nerves:"
    assert output =~ "Nerves Bootstrap:"
  end
end
