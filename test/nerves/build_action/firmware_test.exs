# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.BuildAction.FirmwareTest do
  use ExUnit.Case, async: true

  alias Nerves.BuildAction.Firmware
  alias Nerves.BuildPlan

  test "best compression is the default" do
    assert Firmware.default_config().fwup_compression == :best
  end

  test "rejects invalid compression options" do
    config =
      Firmware.default_config()
      |> Map.merge(%{
        fwup_conf: "fwup.conf",
        fwup_provisioning_conf: "provisioning.conf",
        source_date_epoch: nil,
        fwup_compression: 11
      })

    assert_raise Nerves.InvalidPlan, ~r/Expected :fast or :best/, fn ->
      Firmware.validate!(%BuildPlan{config: config})
    end
  end

  @tag :tmp_dir
  test "rejects outdated fwup on the build plan PATH", %{tmp_dir: tmp_dir} do
    fwup = Path.join(tmp_dir, "fwup")
    File.write!(fwup, "#!/bin/sh\n[ \"$1\" = --version ] || exit 1\nprintf '1.11.0\\n'\n")
    File.chmod!(fwup, 0o755)
    firmware_path = Path.join([tmp_dir, "output", "test.fw"])

    config =
      Firmware.default_config()
      |> Map.merge(%{
        fwup_conf: "fwup.conf",
        fwup_provisioning_conf: nil,
        source_date_epoch: nil,
        firmware_path: firmware_path
      })

    build_plan = %BuildPlan{config: config, env: %{"PATH" => tmp_dir}}

    assert_raise Mix.Error, ~r/fwup ~> 1\.12 is required.*You are running 1\.11\.0/s, fn ->
      Firmware.image_creation(build_plan, [])
    end

    refute File.exists?(Path.dirname(firmware_path))
  end
end
