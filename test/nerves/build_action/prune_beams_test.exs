# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.BuildAction.PruneBeamsTest do
  use ExUnit.Case, async: false

  alias Nerves.BuildAction.PruneBeams
  alias Nerves.BuildPlan

  @moduletag :tmp_dir

  setup %{tmp_dir: tmp_dir} do
    previous = Application.fetch_env(:nerves, :prune_beams)
    Application.delete_env(:nerves, :prune_beams)

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:nerves, :prune_beams, value)
        :error -> Application.delete_env(:nerves, :prune_beams)
      end
    end)

    release = %Mix.Release{name: :test, version: "0.1.0", path: tmp_dir}
    %{release: release}
  end

  test "trims the default namespace and descendants across applications", %{release: release} do
    files = [
      "lib/mix-1/ebin/Elixir.Mix.beam",
      "lib/other-1/ebin/Elixir.Mix.Tasks.beam",
      "lib/other-1/ebin/Elixir.Mixer.beam",
      "lib/other-1/ebin/Elixir.Mix.Tasks.MyTask.txt"
    ]

    write_files(release, files)
    assert PruneBeams.post_assemble_steps(%BuildPlan{}, release, []) == release
    assert remaining_files(release, files) == Enum.drop(files, 2)
  end

  test "prune option replaces the default and supports multiple namespaces", %{
    release: release
  } do
    files = [
      "lib/app/ebin/Elixir.MyApp.Build.beam",
      "lib/app/ebin/Elixir.MyApp.Build.Step.beam",
      "lib/app/ebin/custom.task.beam",
      "lib/app/ebin/Elixir.MyApp.Builder.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.Example.beam"
    ]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, prune: [MyApp.Build, :custom])
    assert remaining_files(release, files) == Enum.drop(files, 3)
  end

  test "an empty prune list disables trimming", %{release: release} do
    files = ["lib/app/ebin/Elixir.MyApp.Build.beam", "lib/app/ebin/Elixir.Mix.Task.Foo.beam"]
    write_files(release, files)

    PruneBeams.post_assemble_steps(%BuildPlan{}, release, prune: [])
    assert remaining_files(release, files) == files
  end

  test "application configuration sets prune and keep namespaces", %{release: release} do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [MyApp.Build.Keep])

    files = [
      "lib/app/ebin/Elixir.MyApp.Build.Remove.beam",
      "lib/app/ebin/Elixir.MyApp.Build.Keep.beam",
      "lib/app/ebin/Elixir.MyApp.Build.Keep.Child.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.Example.beam"
    ]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, [])
    assert remaining_files(release, files) == tl(files)
  end

  test "action options override individual application configuration options", %{release: release} do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [Mix.Tasks.Keep])

    files = [
      "lib/app/ebin/Elixir.Mix.Tasks.Remove.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.Keep.beam",
      "lib/app/ebin/Elixir.MyApp.Build.Remove.beam"
    ]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, prune: [Mix])
    assert remaining_files(release, files) == tl(files)
  end

  test "application configuration can disable pruning", %{release: release} do
    Application.put_env(:nerves, :prune_beams, prune: [])
    files = ["lib/app/ebin/Elixir.Mix.Task.Example.beam"]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, [])
    assert remaining_files(release, files) == files
  end

  test "action keep option overrides application keep while retaining its prune list", %{
    release: release
  } do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [MyApp.Build.Keep])
    files = ["lib/app/ebin/Elixir.MyApp.Build.Keep.beam", "lib/app/ebin/Elixir.Mix.Task.Foo.beam"]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, keep: [])
    assert remaining_files(release, files) == [List.last(files)]
  end

  test "keep namespaces protect themselves and descendants but not partial matches", %{
    release: release
  } do
    files = [
      "lib/app/ebin/Elixir.Mix.Tasks.KeepAnyway.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.KeepAnyway.Child.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.KeepAnywayElse.beam",
      "lib/app/ebin/Elixir.Mix.Tasks.Remove.beam",
      "lib/app/ebin/Elixir.MyApp.Other.beam"
    ]

    write_files(release, files)
    PruneBeams.post_assemble_steps(%BuildPlan{}, release, keep: [Mix.Tasks.KeepAnyway])

    assert remaining_files(release, files) == [
             Enum.at(files, 0),
             Enum.at(files, 1),
             Enum.at(files, 4)
           ]
  end

  defp write_files(release, files) do
    Enum.each(files, fn file ->
      path = Path.join(release.path, file)
      File.mkdir_p!(Path.dirname(path))
      File.write!(path, "")
    end)
  end

  defp remaining_files(release, files) do
    Enum.filter(files, &File.exists?(Path.join(release.path, &1)))
  end
end
