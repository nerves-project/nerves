# SPDX-FileCopyrightText: 2016 Justin Schneck
# SPDX-FileCopyrightText: 2022 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves do
  @moduledoc """
  Nerves tooling for building embedded Elixir

  Please see the [getting started guides](getting-started.html) for using Nerves.
  """

  alias Nerves.BuildPlan
  alias Nerves.HostOTPCheck
  alias Nerves.MixPackage
  alias Nerves.MixUtils
  alias Nerves.Paths

  @build_plan_key {__MODULE__, :build_plan}

  @doc false
  @spec export_env() :: :ok
  def export_env() do
    _build_plan =
      build_plan()
      |> Nerves.ArtifactResolver.resolve()
      |> BuildPlan.run_planning_actions(:post_extract)
      |> BuildPlan.validate!()
      |> sync_env()
      |> cache_build_plan(true)

    :ok
  end

  @doc """
  Get the current Nerves build plan

  If you're writing a custom `Nerves.BuildAction`, use the `build_plan` that's passed
  to the callbacks. This is handy for situations where the plan isn't easily accessible
  and for debug.
  """
  @spec build_plan() :: BuildPlan.t()
  def build_plan() do
    case :persistent_term.get(@build_plan_key, nil) do
      nil ->
        MixPackage.nerves_packages_in_compile_order()
        |> create_build_plan()
        |> cache_build_plan(false)

      {build_plan, _} ->
        build_plan
    end
  end

  @doc """
  Return the environment variables set by the current Nerves build plan
  """
  @spec build_env() :: %{String.t() => String.t()}
  def build_env() do
    build_plan() |> BuildPlan.fetch_interpolated_env!()
  end

  @doc """
  Inject Nerves release steps

  This makes sure that the Nerves tooling is available to affect the
  Mix release process.

  This call belongs in your project's `mix.exs`'s `release/0` function:

  ```
  def release do
    [
      ...
      steps: [&Nerves.init_release/1, :assemble],
      ...
    ]
  end
  ```
  """
  @spec init_release(Mix.Release.t()) :: Mix.Release.t()
  def init_release(%Mix.Release{steps: steps, options: options} = release) do
    new_steps =
      steps
      |> insert_before(:assemble, &Nerves.pre_assemble/1)
      |> insert_after(:assemble, &Nerves.post_assemble/1)

    new_options =
      Keyword.merge(options,
        quiet: true,
        include_executables_for: []
      )

    _ = File.rm_rf!(release.path)

    %{release | steps: new_steps, options: new_options}
  end

  defp insert_after(steps, match, step) do
    Enum.flat_map(steps, fn current ->
      if current == match, do: [current, step], else: [current]
    end)
  end

  defp insert_before(steps, match, step) do
    Enum.flat_map(steps, fn current ->
      if current == match, do: [step, current], else: [current]
    end)
  end

  @doc """
  Return the ERTS path for the release

  On target builds, returns the path to the cross-compiled ERTS from the
  Nerves system artifact. On host, returns `true` to use the host ERTS.

  This call belongs in your project's `mix.exs`'s `release/0` function:

  ```
  def release do
    [
      ...
      include_erts: &Nerves.erts/0,
      ...
    ]
  end
  ```
  """
  @spec erts() :: Path.t() | true
  def erts() do
    build_plan = build_plan()

    cond do
      Mix.target() == :host ->
        # No target erts needed
        true

      build_plan.packages == [] ->
        message = """
        Mix target is set, but there aren't any Nerves-aware libraries available

        Please check your project's `mix.exs` to make sure that `:#{Mix.target()}`git  is
        the right spelling and that there are dependencies that use it.
        """

        raise Nerves.InvalidPlan, message: message

      build_plan.erts == true ->
        message = """
        No Nerves package is supplying an Erlang runtime

        Here are the Nerves packages for Mix target #{Mix.target()}:

        #{Enum.map_join(build_plan.packages, "\n", fn package -> to_string(package.app) end)}
        """

        raise Nerves.InvalidPlan, message: message

      not HostOTPCheck.compatible_target_otp_version?(build_plan.erts) ->
        message = """
        Major version mismatch between host and target Erlang/OTP versions

          Host version: #{System.otp_release()}
          Target version: #{HostOTPCheck.target_otp_release(build_plan.erts)}

        This will likely cause Erlang code compiled for the target to fail in
        unexpected ways.

        The easiest way to fix this is to install Erlang/OTP #{HostOTPCheck.target_otp_version(build_plan.erts)} on
        your host. See the Nerves installation guide for doing this using a
        tool version manager like `asdf`.

        The Erlang/OTP version used on the target is usually provided by a
        Nerves system (nerves_system_*) dependency. If you recently updated
        your dependencies, that may have caused the change. Official Nerves
        Systems report Erlang/OTP updates in the CHANGELOG.md file that comes
        with the release.

        If you need to run a particular version of Erlang/OTP on your target,
        you can lock the nerves_system_* dependency in your mix.exs to an older
        version. This route prevents you from receiving security updates from
        the official systems. Another option is to build a custom Nerves system
        that compiles in your desired Erlang/OTP version. See the Nerves
        documentation for custom systems.
        """

        raise Nerves.InvalidPlan, message: message

      true ->
        build_plan.erts
    end
  end

  # Mix release step
  @doc false
  @spec pre_assemble(Mix.Release.t()) :: Mix.Release.t()
  def pre_assemble(%Mix.Release{} = release) do
    # TODO - make this prettier
    run_release_actions(release, build_plan(), :pre_assemble_steps)
  end

  @doc false
  @spec post_assemble(Mix.Release.t()) :: Mix.Release.t()
  def post_assemble(%Mix.Release{} = release) do
    build_plan = build_plan()

    MixUtils.info("Building firmware...")

    new_release =
      release
      |> run_release_actions(build_plan, :post_assemble_steps)
      |> run_release_actions(build_plan, :rootfs_creation_steps)

    BuildPlan.run_simple_actions(build_plan, :pre_image_creation)
    BuildPlan.run_simple_actions(build_plan, :image_creation)
    BuildPlan.run_simple_actions(build_plan, :post_image_creation)

    new_release
  end

  defp run_release_actions(release, build_plan, step) do
    BuildPlan.run_release_actions(build_plan, release, step)
  end

  @doc false
  @spec create_build_plan([MixPackage.t()], keyword()) :: BuildPlan.t()
  def create_build_plan(all_packages, config \\ []) do
    %BuildPlan{config: Map.new(config)}
    |> add_base_configuration(all_packages)
    |> add_per_package_plans(all_packages)
    |> BuildPlan.run_planning_actions(:pre_download)
    |> BuildPlan.merge_config(user_override_config())
  end

  defp default_os_env() do
    %{
      "PATH" => System.get_env("PATH", ""),
      "NERVES_APP" => File.cwd!(),
      "AR_FOR_BUILD" => "ar",
      "AS_FOR_BUILD" => "as",
      "CC_FOR_BUILD" => "cc",
      "GCC_FOR_BUILD" => "gcc",
      "CXX_FOR_BUILD" => "g++",
      "LD_FOR_BUILD" => "ld",
      "CPPFLAGS_FOR_BUILD" => "",
      "CFLAGS_FOR_BUILD" => "",
      "CXXFLAGS_FOR_BUILD" => "",
      "LDFLAGS_FOR_BUILD" => ""
    }
  end

  defp add_base_configuration(build_plan, packages) do
    package_infos =
      for dep <- packages do
        config = dep.config
        source_files = artifact_source_files(config, dep)

        %{
          app: dep.app,
          path: dep.dest,
          version: config[:version],
          deps: dep.deps,
          artifact_path: Nerves.Paths.artifact_dir(dep.app, config[:version]),
          artifact_command_args: %{},
          download_path: Nerves.Paths.download_dir(dep.app, config[:version]),
          download_validators: [],
          downloads: [],
          extractors: [],
          dockerfile: dockerfile_path(config, dep.dest),
          artifact_source_files: source_files,
          artifact_source_excludes: [],
          source_fingerprint: Nerves.Fingerprint.fingerprint(source_files),
          validated_files: []
        }
      end

    base_config = %{host_tuple: Nerves.TargetTuple.new()}

    config =
      [
        base_config,
        # TODO: Move the additions of the default config to the actions.
        Nerves.BuildAction.Rootfs.default_config(),
        Nerves.BuildAction.Firmware.default_config(),
        user_app_config(),
        build_plan.config
      ]
      |> Enum.reduce(%{}, &Map.merge(&2, &1))

    %{
      build_plan
      | host_build?: Mix.target() == :host,
        packages: package_infos,
        config: config,
        env: default_os_env(),
        actions: []
    }
  end

  defp user_app_config() do
    firmware_config = Application.get_env(:nerves, :firmware) || []

    [
      source_date_epoch: Application.get_env(:nerves, :source_date_epoch),
      fwup_conf: firmware_config[:fwup_conf],
      fwup_provisioning_conf: firmware_config[:provisioning],
      fwup_compression: firmware_config[:fwup_compression],
      rootfs_overlay: firmware_config[:rootfs_overlay]
    ]
    |> Enum.reject(fn {_, v} -> is_nil(v) end)
    |> Map.new()
  end

  defp user_override_config() do
    firmware_config = Application.get_env(:nerves, :firmware) || []

    [
      rootfs_type: firmware_config[:rootfs_type],
      bootfile: firmware_config[:bootfile],
      fwup_conf: firmware_config[:fwup_conf],
      fwup_provisioning_conf: MixUtils.provisioning_path(firmware_config[:provisioning])
    ]
    |> Enum.reject(fn {_, v} -> is_nil(v) end)
    |> Map.new()
  end

  defp dockerfile_path(config, package_path) do
    dockerfile =
      get_in(config, [:nerves, :dockerfile]) ||
        get_in(config, [:nerves_package, :dockerfile])

    if dockerfile, do: Path.expand(dockerfile, package_path)
  end

  defp artifact_source_files(config, dep) do
    # The package author specifies which files have information used
    # to create the artifact.
    #
    # Nerves 2.x uses `:artifact_source_files`
    # Nerves 1.x uses `:checksum` (not original intention, but works.)
    # If unspecified, use the hex package files
    # Finally, use `mix.exs` since it's better than nothing.
    file_patterns =
      config[:nerves][:artifact_source_files] || config[:nerves_package][:checksum] ||
        config[:package][:files] || ["mix.exs"]

    paths =
      file_patterns
      |> Paths.expand_file_patterns(dep.dest)
      |> Enum.reject(&(Path.basename(&1) == "checksum.exs"))

    missing_paths = Enum.reject(paths, &File.exists?/1)

    if missing_paths != [] do
      raise Nerves.InvalidPlan,
        message: """
        Artifact source files are missing

        The following files couldn't be found:
        #{Enum.join(missing_paths, "\n")}

        Please update #{dep.app}'s `mix.exs` to fix the filename or check
        whether the file exists.

        For Nerves 2 packages, update the `:nerves` configuration's `:artifact_source_files`.
        For Nerves 1 packages, update the `:nerves_package` configuration's `:checksum`.

        If neither are specified, Nerves uses the Hex package `:files` list or
        `mix.exs`. It's generally better to specify the source files since this
        list determines when a change to the package changes the validity of the
        artifact and require rebuilds.
        """
    end

    paths
  end

  defp add_per_package_plans(build_plan, packages) do
    Enum.reduce(packages, build_plan, &add_to_plan/2)
  end

  defp add_to_plan(package, build_plan) do
    nerves_config =
      package.config[:nerves] ||
        convert_nerves_v1_package(package.app, package.config[:nerves_package])

    add_configuration(build_plan, nerves_config)
  end

  defp convert_nerves_v1_package(app, legacy_config) do
    case nerves_v1_action(legacy_config[:type]) do
      nil ->
        []

      action ->
        opts =
          [
            app: app,
            artifact_sites: legacy_config[:artifact_sites] || [],
            package_env: legacy_config[:env] || [],
            build_runner_opts: legacy_config[:build_runner_opts] || []
          ] ++ Keyword.take(legacy_config, [:artifact_public_keys, :artifact_checksum])

        [actions: [{action, opts}]]
    end
  end

  defp nerves_v1_action(:system), do: Nerves.BuildAction.NervesV1System
  defp nerves_v1_action(:toolchain), do: Nerves.BuildAction.NervesV1Toolchain
  defp nerves_v1_action(_), do: nil

  # TODO: Move this to BuildPlan somehow since it's tightly coupled to that code.
  defp add_configuration(%BuildPlan{} = build_plan, nerves_config) do
    build_plan = merge_declared_fields(build_plan, nerves_config)

    case nerves_config[:plan_callback] do
      callback when is_function(callback, 1) -> callback.(build_plan)
      nil -> build_plan
    end
  end

  defp merge_declared_fields(build_plan, nerves_config) do
    build_plan
    |> BuildPlan.merge_config(nerves_config[:config] || [])
    |> merge_lists(nerves_config)
    |> maybe_merge_env(nerves_config[:env])
    |> merge_packages(nerves_config[:packages])
  end

  @list_fields [
    :actions
  ]
  defp merge_lists(build_plan, nerves_config) do
    Enum.reduce(@list_fields, build_plan, fn field, plan ->
      case nerves_config[field] do
        nil -> plan
        values when is_list(values) -> Map.update!(plan, field, &(&1 ++ values))
      end
    end)
  end

  defp maybe_merge_env(build_plan, nil), do: build_plan
  defp maybe_merge_env(build_plan, env), do: BuildPlan.merge_env(build_plan, env)

  defp merge_packages(build_plan, nil), do: build_plan

  defp merge_packages(build_plan, packages) do
    indexed_packages = Map.new(packages, fn package -> {package.app, package} end)

    # build_plan.packages' order must be preserved here.
    merged =
      Enum.map(build_plan.packages, fn package ->
        case Map.get(indexed_packages, package.app) do
          nil -> package
          updates -> Map.merge(package, updates)
        end
      end)

    %{build_plan | packages: merged}
  end

  defp cache_build_plan(%BuildPlan{} = build_plan, finalized?) do
    case :persistent_term.get(@build_plan_key, nil) do
      {_, true} -> raise RuntimeError, message: "No more updates allowed to build plan!"
      _ -> :ok
    end

    :persistent_term.put(@build_plan_key, {build_plan, finalized?})

    build_plan
  end

  defp sync_env(%BuildPlan{} = build_plan) do
    BuildPlan.fetch_interpolated_env!(build_plan) |> System.put_env()

    build_plan
  end

  @doc """
  Returns the Nerves version as a binary
  """
  @spec version() :: String.t()
  def version() do
    Application.spec(:nerves, :vsn) |> to_string()
  end
end
