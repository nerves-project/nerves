# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Mix.Tasks.Nerves.EnvTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureIO

  alias Nerves.BuildPlan
  alias Nerves.BuildPlanHelpers
  alias Nerves.EnvHelpers

  setup do
    BuildPlanHelpers.reset_plan()

    env = %{
      "CMAKE_TOOLCHAIN_FILE" => "${MY_SYSTEM_DIR}/nerves.cmake",
      "MY_SYSTEM_DIR" => "/build/custom system"
    }

    :persistent_term.put({Nerves, :build_plan}, {%BuildPlan{env: env}, true})
    EnvHelpers.put_env("UNRELATED_ENV_TEST", "not in the plan")
  end

  test "prints the managed names and their interpolated values by default" do
    output = capture_io(fn -> Mix.Task.rerun("nerves.env") end)

    assert output == """
           CMAKE_TOOLCHAIN_FILE=/build/custom system/nerves.cmake
           MY_SYSTEM_DIR=/build/custom system
           """
  end

  test "prints only the managed names with --keys" do
    output = capture_io(fn -> Mix.Task.rerun("nerves.env", ["--keys"]) end)

    assert output == "CMAKE_TOOLCHAIN_FILE\nMY_SYSTEM_DIR\n"
  end

  test "prints the environment when the Mix shell is quiet" do
    shell = Mix.shell()
    on_exit(fn -> Mix.shell(shell) end)
    Mix.shell(Mix.Shell.Quiet)

    assert capture_io(fn -> Mix.Task.rerun("nerves.env") end) =~
             "CMAKE_TOOLCHAIN_FILE=/build/custom system/nerves.cmake\n"

    assert capture_io(fn -> Mix.Task.rerun("nerves.env", ["--keys"]) end) ==
             "CMAKE_TOOLCHAIN_FILE\nMY_SYSTEM_DIR\n"
  end

  test "rejects unexpected arguments" do
    assert_raise Mix.Error, "Usage: mix nerves.env [--keys]", fn ->
      Mix.Task.rerun("nerves.env", ["--unknown"])
    end
  end
end
