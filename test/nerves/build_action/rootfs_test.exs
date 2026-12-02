# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.BuildAction.RootfsTest do
  use ExUnit.Case, async: true

  alias Nerves.BuildAction.Rootfs
  alias Nerves.BuildPlan
  alias Nerves.Tar

  describe "normalize_rootfs_type" do
    test "defaults to squashfs" do
      {default_type, default_args} = Rootfs.normalize_rootfs_type(nil)
      assert default_type == :squashfs
      assert is_list(default_args)
      assert Enum.all?(default_args, &is_binary/1)
    end

    test "known types return args" do
      for type <- [:squashfs, :erofs, :ext4] do
        {normalized_type, args} = Rootfs.normalize_rootfs_type(type)
        assert type == normalized_type
        assert is_list(args)
        assert Enum.all?(args, &is_binary/1)
      end
    end

    test "unknown type raises" do
      assert_raise Mix.Error, fn -> Rootfs.normalize_rootfs_type(:jffs) end
    end
  end

  @tag :tmp_dir
  test "default SquashFS settings match the Nerves 1 mksquashfs defaults", %{tmp_dir: tmp_dir} do
    source = Path.join(tmp_dir, "source")
    release_path = Path.join(tmp_dir, "release")
    File.mkdir_p!(source)
    File.mkdir_p!(release_path)
    File.write!(Path.join(source, "small"), "small file contents")
    File.write!(Path.join(source, "large"), :binary.copy("large file contents", 10_000))

    tar_path = Path.join(tmp_dir, "rootfs.tar")
    Tar.Writer.write_tar(tar_path, Tar.FSReader.scan_directory(source))

    legacy_image = Path.join(tmp_dir, "legacy.squashfs")

    assert {_, 0} =
             System.cmd(
               "mksquashfs",
               [
                 source,
                 legacy_image,
                 "-noappend",
                 "-no-recovery",
                 "-no-progress",
                 "-no-xattrs",
                 "-quiet",
                 "-no-tailends"
               ],
               stderr_to_stdout: true
             )

    image = Path.join(tmp_dir, "rootfs.squashfs")

    plan = %BuildPlan{
      config: %{
        rootfs_inputs: [tar_path],
        images_path: tmp_dir,
        rootfs_path: image,
        rootfs_type: :squashfs,
        target_release_path: ".",
        bootfile: "start.boot"
      }
    }

    release = %Mix.Release{path: release_path, version_path: release_path}
    assert Rootfs.rootfs_creation_steps(plan, release, []) == release

    {legacy_info, 0} = System.cmd("unsquashfs", ["-s", legacy_image])
    {info, 0} = System.cmd("unsquashfs", ["-s", image])

    settings = [
      "Compression gzip",
      "Block size 131072",
      "Filesystem is exportable via NFS",
      "Inodes are compressed",
      "Data is compressed",
      "Uids/Gids (Id table) are compressed",
      "Fragments are compressed",
      "Tailends are not packed into fragments",
      "Xattrs are not stored",
      "Duplicates are removed"
    ]

    for setting <- settings do
      assert legacy_info =~ setting
      assert info =~ setting
    end

    assert System.cmd("unsquashfs", ["-cat", image, "small"]) ==
             {File.read!(Path.join(source, "small")), 0}

    assert System.cmd("unsquashfs", ["-cat", image, "large"]) ==
             {File.read!(Path.join(source, "large")), 0}

    first_image = File.read!(image)
    assert Rootfs.rootfs_creation_steps(plan, release, []) == release
    assert File.read!(image) == first_image
  end
end
