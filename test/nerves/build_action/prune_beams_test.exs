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

    release = %Mix.Release{
      name: :test,
      version: "0.1.0",
      path: Path.join(tmp_dir, "release"),
      erts_source: :code.root_dir(),
      applications: %{},
      steps: [:assemble]
    }

    %{release: release}
  end

  test "assembles boot scripts and app files without the pruned modules", %{tmp_dir: tmp_dir} do
    config = [app: :prune_fixture, version: "0.1.0"]
    source = write_app(tmp_dir, :prune_fixture, [Mix, Mix.Tasks.Remove, Mixer])
    source_ebin = Path.join(source[:path], "ebin")
    true = Code.prepend_path(source_ebin)
    on_exit(fn -> Code.delete_path(source_ebin) end)

    release =
      Mix.Release.from_config!(nil, config,
        path: Path.join(tmp_dir, "release"),
        strip_beams: false
      )

    sasl_ebin = Path.join(release.applications.sasl[:path], "ebin")

    if String.to_charlist(sasl_ebin) not in :code.get_path() do
      true = Code.prepend_path(sasl_ebin)
      on_exit(fn -> Code.delete_path(sasl_ebin) end)
    end

    staged = prune(release)
    staged_ebin = Path.join(staged.applications.prune_fixture[:path], "ebin")
    assert Path.basename(Path.dirname(staged_ebin)) == "prune_fixture"
    refute File.read!(Path.join(staged_ebin, "prune_fixture.app")) =~ "\n"
    refute File.exists?(Path.join(staged_ebin, "Elixir.Mix.Tasks.Remove.beam"))
    assert File.exists?(Path.join(source_ebin, "Elixir.Mix.Tasks.Remove.beam"))
    refute File.exists?(release.version_path)

    File.mkdir_p!(release.version_path)

    for {name, modes} <- staged.boot_scripts do
      boot_path = Path.join(release.version_path, to_string(name))
      assert :ok = Mix.Release.make_boot_script(staged, boot_path, modes)
      {:script, _, instructions} = File.read!(boot_path <> ".boot") |> :erlang.binary_to_term()
      loaded = for {:primLoad, modules} <- instructions, module <- modules, do: module
      assert Mix in loaded
      refute Mix.Tasks.Remove in loaded
      assert Mixer in loaded
      assert {:path, [~c"$RELEASE_LIB/prune_fixture-1/ebin"]} in instructions
    end

    assert Mix.Release.copy_app(staged, :prune_fixture)
    installed = Path.join(release.path, "lib/prune_fixture-1/ebin")
    refute File.exists?(Path.join(installed, "Elixir.Mix.Tasks.Remove.beam"))
    assert File.exists?(Path.join(installed, "Elixir.Mix.beam"))
    assert File.exists?(Path.join(installed, "Elixir.Mixer.beam"))
    assert File.exists?(Path.join(installed, "Elixir.Mix.Task.txt"))
    assert File.read!(Path.join(installed, "../priv/data")) == "runtime data"

    assert {:ok, [{:application, :prune_fixture, installed_spec}]} =
             :file.consult(Path.join(installed, "prune_fixture.app"))

    assert installed_spec[:modules] == [Mix, Mixer]
    assert app_modules(release, :prune_fixture) == [Mix, Mix.Tasks.Remove, Mixer]

    assert staged.steps == [:assemble]
    assert File.dir?(staged_ebin)
    assert String.to_charlist(staged_ebin) in :code.get_path()
    assert Path.relative_to(staged_ebin, release.path) == staged_ebin
  end

  test "a new build replaces staged files from the previous build", ctx do
    release = fixture_release(ctx, [Mix.Tasks.Foo, MyApp.Build])
    first = prune(release)
    second = prune(release, prune: [MyApp.Build])

    path = second.applications.prune_fixture[:path]
    assert path == first.applications.prune_fixture[:path]
    assert File.exists?(Path.join(path, "ebin/Elixir.Mix.Tasks.Foo.beam"))
    refute File.exists?(Path.join(path, "ebin/Elixir.MyApp.Build.beam"))
    assert app_modules(second) == [Mix.Tasks.Foo]
  end

  test "prunes matching modules across applications but not partial namespace matches", ctx do
    first = write_app(ctx.tmp_dir, :first, [Mix.Tasks])
    second = write_app(ctx.tmp_dir, :second, [Mix.Tasks.Remove, Mix.TasksExtra, Mix.Task])
    release = %{ctx.release | applications: %{first: first, second: second}}

    staged = prune(release)
    assert app_modules(staged, :first) == []
    assert app_modules(staged, :second) == [Mix.TasksExtra, Mix.Task]
  end

  test "prune option replaces the default and supports multiple namespaces", ctx do
    modules = [MyApp.Build, MyApp.Build.Step, :"custom.task", MyApp.Builder, Mix.Tasks.Example]
    release = fixture_release(ctx, modules)

    staged = prune(release, prune: [MyApp.Build, :custom])
    assert app_modules(staged) == Enum.drop(modules, 3)
  end

  test "an empty prune list disables trimming", ctx do
    release = fixture_release(ctx, [MyApp.Build, Mix.Tasks.Foo])
    assert prune(release, prune: []) == release
  end

  test "application configuration sets prune and keep namespaces", ctx do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [MyApp.Build.Keep])
    modules = [MyApp.Build.Remove, MyApp.Build.Keep, MyApp.Build.Keep.Child, Mix.Tasks.Example]

    assert ctx |> fixture_release(modules) |> prune() |> app_modules() == tl(modules)
  end

  test "action options override individual application configuration options", ctx do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [Mix.Tasks.Keep])
    modules = [Mix.Tasks.Remove, Mix.Tasks.Keep, MyApp.Build.Remove]
    release = fixture_release(ctx, modules)

    staged = prune(release, prune: [Mix])
    assert app_modules(staged) == tl(modules)
  end

  test "application configuration can disable pruning", ctx do
    Application.put_env(:nerves, :prune_beams, prune: [])
    release = fixture_release(ctx, [Mix.Tasks.Foo])
    assert prune(release) == release
  end

  test "rejects duplicate pruning actions before staging any files", ctx do
    release = fixture_release(ctx, [Mix.Tasks.Foo])
    build_plan = %BuildPlan{actions: [PruneBeams, {PruneBeams, prune: []}]}

    assert_raise Mix.Error, ~r/PruneBeams can only run once per release/, fn ->
      BuildPlan.run_release_actions(build_plan, release, :pre_assemble_steps)
    end

    refute File.exists?(release.path)
  end

  test "action keep option overrides application keep while retaining its prune list", ctx do
    Application.put_env(:nerves, :prune_beams, prune: [MyApp.Build], keep: [MyApp.Build.Keep])
    release = fixture_release(ctx, [MyApp.Build.Keep, Mix.Task.Foo])

    staged = prune(release, keep: [])
    assert app_modules(staged) == [Mix.Task.Foo]
  end

  test "keep namespaces protect themselves and descendants but not partial matches", ctx do
    release =
      fixture_release(ctx, [
        Mix.Tasks.KeepAnyway,
        Mix.Tasks.KeepAnyway.Child,
        Mix.Tasks.KeepAnywayElse,
        Mix.Tasks.Remove,
        MyApp.Other
      ])

    staged = prune(release, keep: [Mix.Tasks.KeepAnyway])
    assert app_modules(staged) == [Mix.Tasks.KeepAnyway, Mix.Tasks.KeepAnyway.Child, MyApp.Other]
  end

  test "rejects pruning an application callback", ctx do
    release = fixture_release(ctx, [Mix.Tasks.Callback], mod: {Mix.Tasks.Callback, []})

    assert_raise Mix.Error, ~r/application callback Mix.Tasks.Callback/, fn ->
      prune(release)
    end
  end

  test "does not prune OTP apps excluded by include_erts: false", ctx do
    properties = write_app(ctx.tmp_dir, :prune_fixture, [Mix.Tasks.Foo])
    properties = Keyword.put(properties, :otp_app?, true)
    release = %{ctx.release | applications: %{prune_fixture: properties}, erts_source: nil}

    assert prune(release) == release
  end

  defp prune(release, opts \\ []) do
    build_plan = %BuildPlan{actions: [{PruneBeams, opts}]}
    staged = BuildPlan.run_release_actions(build_plan, release, :pre_assemble_steps)

    for {app, properties} <- staged.applications,
        not properties[:otp_app?],
        properties[:path] != release.applications[app][:path] do
      on_exit(fn -> Code.delete_path(Path.join(properties[:path], "ebin")) end)
    end

    staged
  end

  defp fixture_release(ctx, modules, extra \\ []) do
    properties = write_app(ctx.tmp_dir, :prune_fixture, modules, extra)
    %{ctx.release | applications: %{prune_fixture: properties}}
  end

  defp write_app(tmp_dir, app, modules, extra \\ []) do
    path = Path.join(tmp_dir, "#{app}-1")
    ebin = Path.join(path, "ebin")
    File.mkdir_p!(ebin)

    for module <- modules do
      File.touch!(Path.join(ebin, "#{module}.beam"))
    end

    File.touch!(Path.join(ebin, "Elixir.Mix.Task.txt"))
    File.mkdir_p!(Path.join(path, "priv"))
    File.write!(Path.join(path, "priv/data"), "runtime data")

    spec =
      [
        vsn: ~c"1",
        description: ~c"Pruning fixture",
        registered: [],
        applications: [:kernel, :stdlib, :elixir],
        modules: modules
      ] ++ extra

    File.write!(
      Path.join(ebin, "#{app}.app"),
      :io_lib.format("~tp.~n", [{:application, app, spec}])
    )

    [path: String.to_charlist(path), otp_app?: false, mode: :permanent] ++ spec
  end

  defp app_modules(release, app \\ :prune_fixture) do
    file = Path.join(release.applications[app][:path], "ebin/#{app}.app")
    {:ok, [{:application, ^app, spec}]} = :file.consult(file)
    spec[:modules]
  end
end
