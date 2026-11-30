# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.BuildAction.NervesV1SystemTest do
  use ExUnit.Case, async: false

  alias Nerves.BuildPlan
  alias Nerves.BuildPlanHelpers
  alias Nerves.EnvHelpers
  alias Nerves.Paths

  describe "application firmware configuration" do
    setup do
      previous_firmware_config = Application.get_env(:nerves, :firmware)

      on_exit(fn ->
        if previous_firmware_config do
          Application.put_env(:nerves, :firmware, previous_firmware_config)
        else
          Application.delete_env(:nerves, :firmware)
        end
      end)

      %{package: BuildPlanHelpers.load_package(:nerves_system_rpi0)}
    end

    test "overrides the system provisioning configuration", %{package: package} do
      provisioning = "config/provisioning.conf"
      Application.put_env(:nerves, :firmware, provisioning: provisioning)

      plan = Nerves.create_build_plan([package])

      assert plan.config[:fwup_provisioning_conf] == Path.expand(provisioning)

      assert plan.config[:fwup_conf] ==
               Path.join(hd(plan.packages).artifact_path, "images/fwup.conf")
    end

    test "overrides the system fwup configuration", %{package: package} do
      fwup_conf = "config/fwup.conf"
      Application.put_env(:nerves, :firmware, fwup_conf: fwup_conf)

      plan = Nerves.create_build_plan([package])

      assert plan.config[:fwup_conf] == fwup_conf

      assert plan.config[:fwup_provisioning_conf] ==
               Path.join(hd(plan.packages).artifact_path, "images/fwup_include/provisioning.conf")
    end

    test "resolves provisioning from an application", %{package: package} do
      previous_provisioning = Application.get_env(:nerves, :nerves_provisioning)

      on_exit(fn ->
        if previous_provisioning do
          Application.put_env(:nerves, :nerves_provisioning, previous_provisioning)
        else
          Application.delete_env(:nerves, :nerves_provisioning)
        end
      end)

      Application.put_env(:nerves, :nerves_provisioning, "config/app-provisioning.conf")
      Application.put_env(:nerves, :firmware, provisioning: :nerves)

      plan = Nerves.create_build_plan([package])

      assert plan.config[:fwup_provisioning_conf] == Path.expand("config/app-provisioning.conf")
    end

    test "uses system provisioning when the application has no provisioning path", %{
      package: package
    } do
      Application.put_env(:nerves, :firmware, provisioning: :logger)

      plan = Nerves.create_build_plan([package])

      assert plan.config[:fwup_provisioning_conf] ==
               Path.join(hd(plan.packages).artifact_path, "images/fwup_include/provisioning.conf")
    end
  end

  test "legacy exclusions apply only to the system and its build dependencies" do
    package = %{
      BuildPlanHelpers.package_info(:test_system, "/system", "/artifacts/system")
      | deps: [:nerves_system_br, :test_dependency]
    }

    buildroot = %{
      BuildPlanHelpers.package_info(:nerves_system_br, "/buildroot", "/artifacts/buildroot")
      | artifact_source_excludes: ["./custom-cache"]
    }

    dependency =
      BuildPlanHelpers.package_info(:test_dependency, "/dependency", "/artifacts/dependency")

    unrelated = BuildPlanHelpers.package_info(:unrelated, "/unrelated", "/artifacts/unrelated")
    plan = %BuildPlan{packages: [package, buildroot, dependency, unrelated]}

    plan =
      Nerves.BuildAction.NervesV1System.pre_download(plan,
        app: :test_system,
        artifact_sites: [],
        build_runner_opts: []
      )

    common_excludes = ["./_build", "./deps", "/.git", "./.nerves"]
    assert BuildPlan.find_package(plan, :test_system).artifact_source_excludes == common_excludes

    assert BuildPlan.find_package(plan, :test_dependency).artifact_source_excludes ==
             common_excludes

    assert BuildPlan.find_package(plan, :nerves_system_br).artifact_source_excludes ==
             ["./custom-cache"] ++ common_excludes ++ ["./buildroot", "./buildroot-[0-9]*"]

    assert BuildPlan.find_package(plan, :unrelated).artifact_source_excludes == []
  end

  test "Nerves V1 system creates expected build plan" do
    app = :nerves_system_rpi0
    version = "2.1.1"

    package = BuildPlanHelpers.load_package(app)
    download_path = Paths.download_dir(app, version)
    artifact_path = Paths.artifact_dir(app, version)

    build_plan = Nerves.create_build_plan([package])
    package = BuildPlan.find_package(build_plan, app)
    assert package

    assert package.app == app
    assert package.version == version
    assert package.source_fingerprint == "7BE9066"
    assert package.download_path == download_path

    assert package.download_validators == [
             {:archive, filename: "nerves_system_rpi0-portable-2.1.1-7BE9066.tar.gz"}
           ]

    assert package.dockerfile == Nerves.Container.legacy_system_dockerfile()
    assert package.artifact_command_args == %{"build" => ["source", "all", "legal-info"]}

    assert package.downloads == [
             %{
               version: version,
               filename: "nerves_system_rpi0-portable-2.1.1-7BE9066.tar.gz",
               archive_path:
                 Path.join(download_path, "nerves_system_rpi0-portable-2.1.1-7BE9066.tar.gz"),
               sites: [github_releases: "nerves-project/nerves_system_rpi0"]
             }
           ]

    assert build_plan.config[:bootfile] == "start.boot"

    assert build_plan.config[:rootfs_type] == :squashfs

    assert build_plan.config[:rootfs_inputs] == [Path.join(artifact_path, "images/rootfs.tar")]
    assert build_plan.config[:target_release_path] == "srv/erlang"
    assert build_plan.config[:fwup_conf] == Path.join(artifact_path, "images/fwup.conf")

    # Firmware metadata is pulled from this project, so skip check.

    assert build_plan.actions == [
             Nerves.BuildAction.IExStartupCheck,
             {Nerves.BuildAction.Erlinit,
              [
                base_erlinit_conf: Path.join(package.path, "rootfs_overlay/etc/erlinit.config"),
                shoehorn?: false
              ]},
             {Nerves.BuildAction.SortApps, []},
             {Nerves.BuildAction.AppModes, []},
             Nerves.BuildAction.RemoveMixTasks,
             Nerves.BuildAction.Trimmer,
             Nerves.BuildAction.PruneBeams,
             Nerves.BuildAction.CheckExecutables,
             Nerves.BuildAction.StripAll,
             {Nerves.BuildAction.Rootfs, []},
             {Nerves.BuildAction.Firmware, []},
             {Nerves.BuildAction.NervesV1System,
              app: :nerves_system_rpi0,
              artifact_sites: [github_releases: "nerves-project/nerves_system_rpi0"],
              package_env: [
                {"TARGET_ARCH", "arm"},
                {"TARGET_CPU", "arm1176jzf_s"},
                {"TARGET_OS", "linux"},
                {"TARGET_ABI", "gnueabihf"},
                {"TARGET_GCC_FLAGS",
                 "-mabi=aapcs-linux -mfpu=vfp -marm -fstack-protector-strong -mfloat-abi=hard -mcpu=arm1176jzf-s -fPIE -pie -Wl,-z,now -Wl,-z,relro"}
              ],
              build_runner_opts: [make_args: ["source", "all", "legal-info"]]}
           ]

    # NOTE: rootfs_overlay paths added after untar
    assert build_plan.rootfs_overlays == []

    # NOTE: erts path discovered after untar
    assert build_plan.erts == true
  end

  @tag :tmp_dir
  test "NERVES_SYSTEM overrides download", %{tmp_dir: tmp_dir} do
    system_path = Path.join(tmp_dir, "nerves_system")
    File.mkdir_p!(Path.join(system_path, "images"))
    File.mkdir_p!(Path.join(system_path, "staging/usr/lib/erlang/erts-1"))
    File.mkdir_p!(Path.join(system_path, "staging/usr/lib/erlang/lib/erl_interface-1"))
    File.touch!(Path.join(system_path, "images/rootfs.tar"))
    EnvHelpers.put_env("NERVES_SYSTEM", system_path)

    app = :nerves_system_rpi0
    version = "2.1.1"

    package = BuildPlanHelpers.load_package(app)
    download_path = Paths.download_dir(app, version)

    build_plan = Nerves.create_build_plan([package])
    package = BuildPlan.find_package(build_plan, app)
    assert package

    assert package.app == app
    assert package.version == version
    assert package.source_fingerprint == "7BE9066"
    assert package.download_path == download_path

    # These are some of the more important checks to make sure
    # there aren't any downloads and that the artifact is the provided
    # place.
    assert package.artifact_path == system_path
    assert package.download_validators == []
    assert package.downloads == []
    assert package.extractors == []

    assert build_plan.config[:bootfile] == "start.boot"

    assert build_plan.config[:rootfs_type] == :squashfs

    assert build_plan.config[:rootfs_inputs] == [Path.join(system_path, "images/rootfs.tar")]
    assert build_plan.config[:target_release_path] == "srv/erlang"
    assert build_plan.config[:fwup_conf] == Path.join(system_path, "images/fwup.conf")

    # Firmware metadata is pulled from this project, so skip check.

    assert build_plan.actions == [
             Nerves.BuildAction.IExStartupCheck,
             {Nerves.BuildAction.Erlinit,
              [
                base_erlinit_conf: Path.join(package.path, "rootfs_overlay/etc/erlinit.config"),
                shoehorn?: false
              ]},
             {Nerves.BuildAction.SortApps, []},
             {Nerves.BuildAction.AppModes, []},
             Nerves.BuildAction.RemoveMixTasks,
             Nerves.BuildAction.Trimmer,
             Nerves.BuildAction.PruneBeams,
             Nerves.BuildAction.CheckExecutables,
             Nerves.BuildAction.StripAll,
             {Nerves.BuildAction.Rootfs, []},
             {Nerves.BuildAction.Firmware, []},
             {Nerves.BuildAction.NervesV1System,
              app: :nerves_system_rpi0,
              artifact_sites: [github_releases: "nerves-project/nerves_system_rpi0"],
              package_env: [
                {"TARGET_ARCH", "arm"},
                {"TARGET_CPU", "arm1176jzf_s"},
                {"TARGET_OS", "linux"},
                {"TARGET_ABI", "gnueabihf"},
                {"TARGET_GCC_FLAGS",
                 "-mabi=aapcs-linux -mfpu=vfp -marm -fstack-protector-strong -mfloat-abi=hard -mcpu=arm1176jzf-s -fPIE -pie -Wl,-z,now -Wl,-z,relro"}
              ],
              build_runner_opts: [make_args: ["source", "all", "legal-info"]]}
           ]

    # NOTE: rootfs_overlay paths added after untar
    assert build_plan.rootfs_overlays == []

    # NOTE: erts path discovered after untar
    assert build_plan.erts == true
  end
end
