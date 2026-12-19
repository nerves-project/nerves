# SPDX-FileCopyrightText: 2026 Frank Hunleth
# SPDX-FileCopyrightText: 2026 Jannik Becher
# SPDX-FileCopyrightText: 2026 Thomas Winkler
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Nerves.Container do
  @moduledoc """
  Helpers for managing containers
  """

  # WARNING: I keep on updating this file using an LLM to prototype new things with building Nerves packages.
  # The code has gotten out of hand. It's pretty much confined to here and I've been hand coding the
  # the functionality that escapes. I'm expecting to rewrite this when the dust settles.
  alias Nerves.BuildPlan
  alias Nerves.MixUtils
  alias Nerves.Paths

  @apple_container_default_volume_size "128G"
  @workspace_layout_version 5

  @doc """
  Return the locally cached image built from a package Dockerfile.
  """
  @spec package_image!(String.t(), BuildPlan.package_info()) :: String.t()
  def package_image!(tool, %{dockerfile: dockerfile} = package) when is_binary(dockerfile) do
    ensure_tool_running!(tool)

    if not File.regular?(dockerfile) do
      Mix.raise("Dockerfile for #{package.app} does not exist: #{dockerfile}")
    end

    image = dockerfile_image_name(dockerfile, package)

    if not image_exists?(tool, image) do
      build_image!(tool, image, dockerfile)
    end

    image
  end

  def package_image!(_tool, package) do
    Mix.raise("""
    #{package.app} does not specify a Dockerfile.

    Add `dockerfile: "Dockerfile"` to its `:nerves` configuration.
    """)
  end

  @doc false
  @spec legacy_system_dockerfile() :: Path.t()
  def legacy_system_dockerfile() do
    Path.join(:code.priv_dir(:nerves), "artifact/Dockerfile")
  end

  @doc false
  @spec prepare_artifact_workspace!(BuildPlan.t(), BuildPlan.package_info()) ::
          {String.t(), String.t(), Path.t(), boolean()}
  def prepare_artifact_workspace!(build_plan, package) do
    dl_dir = Paths.download_dir()
    File.mkdir_p!(package.download_path)

    tool = tool()
    image = package_image!(tool, package)
    checksum = workspace_checksum(build_plan, package)
    unchanged? = read_source_checksum(package) == {:ok, checksum}

    Mix.shell().info("Preparing container workspace...")
    ensure_work_dir(tool, package)
    ensure_workspace_writable(tool, package, image)

    unless unchanged? do
      populate_work_dir(build_plan, tool, package, image)
    end

    write_source_checksum(package, checksum)

    {tool, image, dl_dir, unchanged?}
  end

  @doc false
  @spec artifact_run_args(
          BuildPlan.t(),
          BuildPlan.package_info(),
          String.t(),
          String.t(),
          Path.t(),
          [String.t()]
        ) :: [String.t()]
  def artifact_run_args(build_plan, package, tool, image, dl_dir, commands \\ []) do
    artifact_dir = Path.relative_to(package.download_path, dl_dir)
    term = System.get_env("TERM") || "xterm-256color"

    command_args =
      Enum.flat_map(commands, fn command ->
        [command | Map.get(package.artifact_command_args, command, [])]
      end)

    [
      "run",
      "--rm",
      "-it"
    ] ++
      container_user_args(tool) ++
      resource_args(tool) ++
      ccache_args(tool) ++
      [
        "--env",
        "NERVES_BR_DL_DIR=/workspace/dl",
        "--env",
        "HISTFILE=/workspace/.bash_history",
        "--env",
        "TERM=#{term}",
        "--env",
        "NERVES_ARTIFACT_APP=#{package.app}",
        "--env",
        "NERVES_ARTIFACT_VERSION=#{package.version}",
        "--env",
        "NERVES_ARTIFACT_SOURCE_FINGERPRINT=#{package.source_fingerprint}",
        "--env",
        "NERVES_ARTIFACT_DIR=/workspace/dl/#{artifact_dir}",
        "--env",
        "NERVES_HOST_TUPLE=#{Nerves.TargetTuple.host_string(build_plan.config[:host_tuple])}"
      ] ++
      work_mount_args(tool, package) ++
      download_mount_args(tool, dl_dir) ++
      [
        "-w",
        "/workspace/build",
        image
      ] ++ command_args
  end

  @doc """
  Return the container tool to use for builds

  Set `NERVES_CONTAINER_TOOL` to `"container"`, `"podman"`, or `"docker"` to
  override. On Apple Silicon, Apple's `container` CLI is preferred when it is
  installed; Nerves starts its service when needed.
  """
  @spec tool() :: String.t()
  def tool() do
    override = System.get_env("NERVES_CONTAINER_TOOL")

    cond do
      override == "container" -> "container"
      override == "podman" -> "podman"
      override == "docker" -> "docker"
      apple_container_available?() -> "container"
      tool_running?("podman") -> "podman"
      tool_running?("docker") -> "docker"
      true -> "docker"
    end
  end

  # Returns true if the tool is installed and its daemon/VM is reachable.
  defp tool_running?(tool) do
    System.find_executable(tool) != nil and
      match?({_, 0}, MixUtils.cmd(tool, ["info"], stderr_to_stdout: true))
  end

  defp apple_container_available?() do
    match?({:unix, :darwin}, :os.type()) and
      match?("aarch64" <> _, to_string(:erlang.system_info(:system_architecture))) and
      System.find_executable("container") != nil
  end

  @doc """
  Return user/namespace args for the container run command.

  The flags vary by tool and OS:

  * **Podman (any OS)** — adds `--userns=keep-id`, which maps the calling
    user's uid into the container's user namespace. Without this, Podman's
    user namespace remapping strips permissions from bind-mounted files during
    tar extraction (manifesting as 000 instead of 644).

  * **Linux** — adds `--user UID:GID` so that files written to host
    bind-mounted directories are owned by the calling user, not by the
    container's `nerves` user (uid=1005).

  * **Docker on macOS** — no flags needed; Docker Desktop's virtiofs layer
    remaps uids transparently and the Dockerfile's `USER nerves` is correct.
  """
  @spec container_user_args(String.t()) :: [String.t()]
  def container_user_args(tool) do
    podman? = String.contains?(tool, "podman")
    linux? = match?({:unix, :linux}, :os.type())

    userns_args = if podman?, do: ["--userns=keep-id"], else: []

    user_args =
      if linux? do
        {uid, 0} = MixUtils.cmd("id", ["-u"])
        {gid, 0} = MixUtils.cmd("id", ["-g"])
        ["--user", "#{String.trim(uid)}:#{String.trim(gid)}"]
      else
        []
      end

    userns_args ++ user_args
  end

  @doc """
  Return the container volume name for a package's work directory.

  Only used on macOS where bind mounts are slow. On Linux the work
  directory is a regular host path under `_build`.
  """
  @spec volume_name(BuildPlan.package_info()) :: String.t()
  def volume_name(%{app: app}) when is_atom(app), do: "nerves-work-#{app}"

  @doc """
  Return the host-side work directory path for a package.

  On Linux, the build container bind-mounts this directory at `/workspace`.
  The path lives under the Elixir project's `_build` directory so it is
  scoped to the project and ignored by version control.
  """
  @spec work_dir(BuildPlan.package_info()) :: String.t()
  def work_dir(%{app: app}) when is_atom(app) do
    Mix.Project.build_path()
    |> Path.join("nerves")
    |> Path.join(to_string(app))
    |> Path.expand()
  end

  @doc """
  Return docker mount arguments for the work directory.

  On Linux, returns a bind mount from the host work directory.
  On macOS, returns a container volume mount.
  """
  @spec work_mount_args(String.t(), BuildPlan.package_info()) :: [String.t()]
  def work_mount_args(tool, pkg) do
    case :os.type() do
      {:unix, :linux} ->
        host_path = work_dir(pkg)
        ["-v", "#{host_path}:/workspace"]

      _ ->
        vol = volume_name(pkg)
        ensure_volume(tool, vol)
        volume_mount_args(tool, vol, "/workspace")
    end
  end

  @doc """
  Return mount arguments for a host download directory.
  """
  @spec download_mount_args(String.t(), Path.t()) :: [String.t()]
  def download_mount_args("container", path) do
    ["--mount", "type=bind,source=#{Path.expand(path)},target=/workspace/dl"]
  end

  def download_mount_args(_tool, path), do: ["-v", "#{path}:/workspace/dl"]

  defp ccache_args(tool) do
    case System.get_env("NERVES_CCACHE_DIR") do
      path when is_binary(path) and path != "" ->
        path = Path.expand(path)
        File.mkdir_p!(path)

        mount =
          if tool == "container" do
            ["--mount", "type=bind,source=#{path},target=/workspace/ccache"]
          else
            ["-v", "#{path}:/workspace/ccache"]
          end

        mount ++
          [
            "--env",
            "CCACHE_DIR=/workspace/ccache",
            "--env",
            "NERVES_CCACHE_INITIAL_SETUP=#{System.get_env("NERVES_CCACHE_INITIAL_SETUP") || "--max-size=1G"}"
          ]

      _ ->
        []
    end
  end

  @doc """
  Return Apple container VM resource arguments.

  Apple's default container VM has too little memory for Buildroot. Allocate
  all host schedulers and half the host RAM (at least 8 GB), unless overridden
  by `NERVES_CONTAINER_CPUS` or `NERVES_CONTAINER_MEMORY`.
  """
  @spec resource_args(String.t()) :: [String.t()]
  def resource_args("container") do
    cpus = System.get_env("NERVES_CONTAINER_CPUS") || to_string(System.schedulers_online())

    memory =
      System.get_env("NERVES_CONTAINER_MEMORY") || "#{max(div(host_memory_gb(), 2), 8)}G"

    ["--cpus", cpus, "--memory", memory]
  end

  def resource_args(_tool), do: []

  @doc """
  Ensure the work directory or volume exists.

  On Linux, creates the host-side directory tree.
  On macOS, creates the container volume.
  """
  @spec ensure_work_dir(String.t(), BuildPlan.package_info()) :: :ok
  def ensure_work_dir(tool, package) do
    ensure_tool_running!(tool)

    case :os.type() do
      {:unix, :linux} ->
        host_path = work_dir(package)
        File.mkdir_p!(Path.join(host_path, to_string(package.app)))
        File.mkdir_p!(Path.join(host_path, "build"))

        for dep <- package.deps do
          File.mkdir_p!(Path.join(host_path, to_string(dep)))
        end

        :ok

      _ ->
        ensure_volume(tool, volume_name(package))
    end
  end

  defp ensure_tool_running!("container") do
    case MixUtils.cmd("container", ["system", "status"], stderr_to_stdout: true) do
      {_, 0} ->
        :ok

      _ ->
        Mix.shell().info("Starting Apple container system service")

        case MixUtils.cmd(
               "container",
               ["system", "start", "--enable-kernel-install"],
               stderr_to_stdout: true
             ) do
          {_, 0} ->
            :ok

          {output, _} ->
            Mix.raise("""
            The Apple container system service is not running and could not be started.

            #{String.trim(output)}

            Try running `container system start` manually.
            """)
        end
    end
  end

  defp ensure_tool_running!(_tool), do: :ok

  defp ensure_workspace_writable(tool, package, image) do
    if match?({:unix, :linux}, :os.type()) do
      :ok
    else
      ensure_volume_workspace_writable(tool, package, image)
    end
  end

  defp ensure_volume_workspace_writable(tool, package, image) do
    root_user_args =
      if tool == "container", do: ["--uid", "0", "--gid", "0"], else: ["--user", "root"]

    args =
      ["run", "--rm"] ++
        root_user_args ++
        volume_mount_args(tool, volume_name(package), "/mnt/tmp-nerves-workspace") ++
        [
          "--entrypoint",
          "/bin/sh",
          image,
          "-c",
          "chown \"$(stat -c %u:%g /workspace)\" /mnt/tmp-nerves-workspace"
        ]

    case MixUtils.cmd(tool, args, stderr_to_stdout: true) do
      {_, 0} -> :ok
      {output, _} -> Mix.raise("Failed to set workspace ownership: #{String.trim(output)}")
    end
  end

  # Create a container volume if it doesn't already exist.
  # Docker's `volume create` is idempotent, but Podman returns an error
  # if the volume already exists, so check with `volume inspect` first.
  defp ensure_volume(tool, volume_name) do
    if volume_exists_with_tool?(tool, volume_name) do
      :ok
    else
      args =
        if tool == "container" do
          size =
            System.get_env("NERVES_CONTAINER_VOLUME_SIZE") || @apple_container_default_volume_size

          ["volume", "create", volume_name, "-s", size]
        else
          ["volume", "create", volume_name]
        end

      {output, exit_code} = MixUtils.cmd(tool, args, stderr_to_stdout: true)

      if exit_code != 0 do
        Mix.raise("Failed to create container volume #{volume_name}: #{String.trim(output)}")
      end

      :ok
    end
  end

  defp volume_exists_with_tool?("container", volume_name) do
    case MixUtils.cmd("container", ["volume", "list", "-q"], stderr_to_stdout: true) do
      {output, 0} -> volume_name in String.split(output, "\n", trim: true)
      _ -> false
    end
  end

  defp volume_exists_with_tool?(tool, volume_name) do
    match?(
      {_, 0},
      MixUtils.cmd(tool, ["volume", "inspect", volume_name], stderr_to_stdout: true)
    )
  end

  defp volume_mount_args("container", volume_name, target) do
    ["--mount", "type=volume,source=#{volume_name},target=#{target}"]
  end

  defp volume_mount_args(_tool, volume_name, target) do
    ["--mount", "type=volume,src=#{volume_name},target=#{target}"]
  end

  defp host_memory_gb() do
    case MixUtils.cmd("sysctl", ["-n", "hw.memsize"]) do
      {result, 0} ->
        result
        |> String.trim()
        |> String.to_integer()
        |> div(1024 * 1024 * 1024)

      _ ->
        16
    end
  end

  defp image_exists?(tool, image) do
    match?({_, 0}, MixUtils.cmd(tool, ["image", "inspect", image], stderr_to_stdout: true))
  end

  defp build_image!(tool, image, dockerfile) do
    Mix.shell().info("Building artifact image #{image}...")

    args =
      if tool == "container",
        do: [
          "build",
          "--tag",
          image,
          "--build-arg",
          "ELIXIR_VERSION=#{System.version()}",
          "--build-arg",
          "OTP_RELEASE=#{System.otp_release()}",
          Path.dirname(dockerfile)
        ],
        else: [
          "build",
          "-t",
          image,
          "--build-arg",
          "ELIXIR_VERSION=#{System.version()}",
          "--build-arg",
          "OTP_RELEASE=#{System.otp_release()}",
          Path.dirname(dockerfile)
        ]

    {output, exit_code} = MixUtils.cmd(tool, args, stderr_to_stdout: true)

    if exit_code != 0 do
      Mix.raise("Failed to build artifact image #{image}:\n#{output}")
    end
  end

  defp dockerfile_image_name(dockerfile, package) do
    entrypoint = Path.join(Path.dirname(dockerfile), "nerves-artifact")

    entrypoint_contents =
      if File.regular?(entrypoint), do: [File.read!(entrypoint)], else: []

    hash =
      ([
         File.read!(dockerfile),
         System.version(),
         System.otp_release(),
         package.source_fingerprint
       ] ++
         entrypoint_contents)
      |> Enum.join(":")
      |> :erlang.md5()
      |> Base.encode16(case: :lower)
      |> binary_part(0, 12)

    "nerves-artifact:#{hash}"
  end

  @doc """
  Populate the work directory with package source and build deps.

  Refreshes the package source directory (`<pkg.app>/`) and each build dep
  directory while preserving `build/` for incremental builds. On Linux this
  is a direct file copy into the bind-mount path; on macOS it uses either a
  helper container or a temporary bind mount.
  """
  @spec populate_work_dir(BuildPlan.t(), String.t(), BuildPlan.package_info(), String.t()) :: :ok
  def populate_work_dir(build_plan, tool, pkg, image) do
    case :os.type() do
      {:unix, :linux} ->
        populate_work_dir_linux(build_plan, pkg)

      _ ->
        populate_work_dir_volume(build_plan, tool, pkg, image)
    end
  end

  @doc """
  Copy files from the work directory's package subdirectory back to the host.

  Used by `mix nerves.artifact.shell` to retrieve changed files
  (e.g., updated defconfig) when the shell exits.
  On Linux this is a direct file copy; on macOS it uses a helper container or
  a temporary bind mount.
  """
  @spec sync_work_dir(BuildPlan.t(), String.t(), BuildPlan.package_info(), String.t()) :: :ok
  def sync_work_dir(build_plan, tool, package, image) do
    Enum.each([package.app | package.deps], fn app ->
      source_package = BuildPlan.find_package(build_plan, app)

      case {:os.type(), tool} do
        {{:unix, :linux}, _} ->
          src = Path.join(work_dir(package), to_string(source_package.app))
          sync_local_dir(src, source_package)

        {_, "container"} ->
          sync_work_dir_apple_container(package, source_package, image)

        _ ->
          sync_work_dir_docker_volume(tool, package, source_package, image)
      end
    end)

    write_source_checksum(package, workspace_checksum(build_plan, package))
  end

  @doc false
  @spec invalidate_source_checksum(BuildPlan.package_info()) :: :ok
  def invalidate_source_checksum(package) do
    _ = File.rm(checksum_path(package))
    :ok
  end

  @doc false
  @spec workspace_checksum(BuildPlan.t(), BuildPlan.package_info()) :: String.t()
  def workspace_checksum(build_plan, package) do
    image_environment =
      {@workspace_layout_version, File.read!(package.dockerfile), System.version(),
       System.otp_release()}

    [package.app | package.deps]
    |> Enum.reduce(
      :crypto.hash_update(:crypto.hash_init(:sha256), :erlang.term_to_binary(image_environment)),
      fn app, context ->
        source_package = BuildPlan.find_package(build_plan, app)
        metadata = {:app, app, source_package.artifact_source_excludes}
        context = :crypto.hash_update(context, :erlang.term_to_binary(metadata))

        source_package.artifact_source_files
        |> Enum.map(&{source_package.path, &1})
        |> Enum.reduce(context, &hash_path/2)
      end
    )
    |> :crypto.hash_final()
    |> Base.encode16(case: :lower)
  end

  defp hash_path({source, path}, context) do
    relative_path = Path.relative_to(path, source)
    stat = File.lstat!(path)
    metadata = :erlang.term_to_binary({stat.type, relative_path})
    context = :crypto.hash_update(context, metadata)

    case stat.type do
      :regular ->
        context =
          :crypto.hash_update(context, :erlang.term_to_binary({:mode, stat.mode}))

        path
        |> File.stream!(64 * 1024, [])
        |> Enum.reduce(context, fn data, acc ->
          :crypto.hash_update(acc, data)
        end)

      :symlink ->
        :crypto.hash_update(context, File.read_link!(path))

      _ ->
        context
    end
  end

  defp checksum_path(package), do: Path.join(work_dir(package), ".nerves-source-checksum")

  defp read_source_checksum(package), do: File.read(checksum_path(package))

  defp write_source_checksum(package, checksum) do
    path = checksum_path(package)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, checksum)
    :ok
  end

  # --- Linux (bind mount) helpers ---

  defp populate_work_dir_linux(build_plan, pkg) do
    host_path = work_dir(pkg)
    pkg_dest = Path.join(host_path, to_string(pkg.app))
    build_dest = Path.join(host_path, "build")

    # Refresh source
    _ = File.rm_rf(pkg_dest)
    File.mkdir_p!(pkg_dest)
    copy_tree!(pkg, pkg_dest)

    # Refresh build deps
    for dep <- pkg.deps do
      dest = Path.join(host_path, to_string(dep))
      _ = File.rm_rf(dest)
      File.mkdir_p!(dest)

      dep_package = BuildPlan.find_package(build_plan, dep)
      copy_tree!(dep_package, dest)
    end

    # Ensure build exists
    File.mkdir_p!(build_dest)

    :ok
  end

  defp copy_tree!(%{path: src_dir, artifact_source_excludes: excludes}, dest_dir) do
    archive =
      Path.join(staging_dir(), "nerves-copy-#{System.unique_integer([:positive])}.tar")

    {root_excludes, tar_excludes} =
      Enum.split_with(excludes, fn pattern ->
        String.starts_with?(pattern, ["./", "/"]) and Path.dirname(pattern) in [".", "/"]
      end)

    tar_create_args =
      ["cf", archive] ++
        Enum.map(tar_excludes, &"--exclude=#{&1}") ++
        ["-C", src_dir] ++ tar_source_entries(src_dir, root_excludes)

    try do
      case MixUtils.cmd("tar", tar_create_args, stderr_to_stdout: true) do
        {_, 0} ->
          case MixUtils.cmd("tar", ["xf", archive, "-C", dest_dir], stderr_to_stdout: true) do
            {_, 0} ->
              :ok

            {output, _} ->
              Mix.raise("Failed to extract staged copy into #{dest_dir}: #{String.trim(output)}")
          end

        {output, _} ->
          Mix.raise("Failed to copy #{src_dir} to #{dest_dir}: #{String.trim(output)}")
      end
    after
      File.rm(archive)
    end
  end

  defp tar_source_entries(_src_dir, []), do: ["."]

  defp tar_source_entries(src_dir, root_excludes) do
    # BSD tar treats "./buildroot" as unanchored and would also skip patches/buildroot.
    cwd = String.to_charlist(src_dir)

    excluded =
      for pattern <- root_excludes,
          entry <- :filelib.wildcard(String.to_charlist(Path.basename(pattern)), cwd),
          into: MapSet.new(),
          do: List.to_string(entry)

    case File.ls!(src_dir) |> Enum.reject(&MapSet.member?(excluded, &1)) do
      [] -> ["-T", "/dev/null"]
      entries -> Enum.map(entries, &("./" <> &1))
    end
  end

  defp with_staged_tree(package, fun) do
    staged_dir =
      Path.join(staging_dir(), "nerves-stage-#{System.unique_integer([:positive])}")

    try do
      File.mkdir_p!(staged_dir)
      copy_tree!(package, staged_dir)
      fun.(staged_dir)
    after
      File.rm_rf(staged_dir)
    end
  end

  defp staging_dir() do
    path = Path.join([Mix.Project.build_path(), "nerves", "staging"])
    File.mkdir_p!(path)
    path
  end

  defp sync_local_dir(src, package) do
    Enum.each(package.artifact_source_files, fn destination ->
      relative = Path.relative_to(destination, package.path)
      source = Path.join(src, relative)

      if file_changed?(source, destination) do
        print_changed_file(package, relative)
        File.mkdir_p!(Path.dirname(destination))
        File.cp!(source, destination)
      end
    end)

    :ok
  end

  defp file_changed?(source, destination) do
    with {:ok, source_stat} <- File.lstat(source),
         {:ok, destination_stat} <- File.lstat(destination),
         true <- source_stat.type == destination_stat.type do
      case source_stat.type do
        :symlink ->
          File.read_link!(source) != File.read_link!(destination)

        _ ->
          source_stat.mode != destination_stat.mode ||
            not match?({_, 0}, MixUtils.cmd("cmp", ["-s", source, destination]))
      end
    else
      _ -> true
    end
  end

  # --- macOS (volume) helpers ---

  defp populate_work_dir_volume(build_plan, tool, pkg, image) do
    if tool == "container" do
      populate_work_dir_apple_container(build_plan, pkg, image)
    else
      populate_work_dir_docker_volume(build_plan, tool, pkg, image)
    end
  end

  defp populate_work_dir_apple_container(build_plan, pkg, image) do
    volume = volume_name(pkg)
    destination = "/workspace/#{pkg.app}"

    copy_staged_tree_to_apple_volume(pkg, volume, destination, image)

    Enum.each(pkg.deps, fn dep ->
      dep_package = BuildPlan.find_package(build_plan, dep)
      copy_staged_tree_to_apple_volume(dep_package, volume, "/workspace/#{dep}", image)
    end)

    prepare_apple_build_dir(volume, image)
  end

  # Apple's container CLI does not provide Docker's `cp` command. Copy staged
  # sources through a temporary bind mount into the case-sensitive EXT4 volume.
  defp copy_staged_tree_to_apple_volume(source, volume, destination, image) do
    with_staged_tree(source, fn staged_path ->
      args =
        [
          "run",
          "--rm",
          "--uid",
          "0",
          "--gid",
          "0"
        ] ++
          volume_mount_args("container", volume, "/workspace") ++
          [
            "--mount",
            "type=bind,source=#{staged_path},target=/source,readonly",
            "--entrypoint",
            "/bin/sh",
            image,
            "-c",
            "rm -rf #{destination} && mkdir -p #{destination} && cp -a /source/. #{destination} && chown -R \"$(stat -c %u:%g /workspace)\" #{destination}"
          ]

      case MixUtils.cmd("container", args, stderr_to_stdout: true) do
        {_, 0} ->
          :ok

        {output, _} ->
          Mix.raise("Failed to copy source into container volume: #{String.trim(output)}")
      end
    end)
  end

  defp prepare_apple_build_dir(volume, image) do
    args =
      [
        "run",
        "--rm",
        "--uid",
        "0",
        "--gid",
        "0"
      ] ++
        volume_mount_args("container", volume, "/workspace") ++
        [
          "--entrypoint",
          "/bin/sh",
          image,
          "-c",
          "mkdir -p /workspace/build && chown -R \"$(stat -c %u:%g /workspace)\" /workspace/build"
        ]

    case MixUtils.cmd("container", args, stderr_to_stdout: true) do
      {_, 0} ->
        :ok

      {output, _} ->
        Mix.raise("Failed to prepare container build directory: #{String.trim(output)}")
    end
  end

  defp populate_work_dir_docker_volume(build_plan, tool, pkg, image) do
    vol = volume_name(pkg)
    pkg_dir = "/workspace/#{pkg.app}"

    # Prepare volume directories using a short-lived container run as root.
    # Previous contents may be owned by root or another UID, so root is
    # needed for the rm. After recreating, chown to the image's default
    # user (nerves) so the build container can write to them.
    dep_dirs =
      Enum.map_join(pkg.deps, " ", fn app -> "/workspace/#{app}" end)

    rm_dirs = "#{pkg_dir} #{dep_dirs}" |> String.trim()
    all_dirs = "#{pkg_dir} #{dep_dirs} /workspace/build" |> String.trim()

    {output, exit_code} =
      MixUtils.cmd(
        tool,
        [
          "run",
          "--rm",
          "--user",
          "root",
          "--mount",
          "type=volume,src=#{vol},target=/workspace",
          "--entrypoint",
          "/bin/sh",
          image,
          "-c",
          "rm -rf #{rm_dirs} && mkdir -p #{all_dirs} && chown -R \"$(stat -c %u:%g /workspace)\" #{all_dirs}"
        ],
        stderr_to_stdout: true
      )

    if exit_code != 0 do
      Mix.raise("Failed to prepare volume directories: #{String.trim(output)}")
    end

    copy_staged_tree_to_docker_volume(tool, pkg, vol, pkg_dir, image)

    Enum.each(pkg.deps, fn dep ->
      dep_package = BuildPlan.find_package(build_plan, dep)
      copy_staged_tree_to_docker_volume(tool, dep_package, vol, "/workspace/#{dep}", image)
    end)

    :ok
  end

  # A stopped container does not have its volumes mounted, so `docker cp`
  # writes into its writable layer instead of the named workspace volume.
  defp copy_staged_tree_to_docker_volume(tool, source, volume, destination, image) do
    with_staged_tree(source, fn staged_path ->
      args = [
        "run",
        "--rm",
        "--user",
        "root",
        "--mount",
        "type=volume,src=#{volume},target=/workspace",
        "--mount",
        "type=bind,src=#{staged_path},target=/source,readonly",
        "--entrypoint",
        "/bin/sh",
        image,
        "-c",
        "cp -a /source/. #{destination} && chown -R \"$(stat -c %u:%g /workspace)\" #{destination}"
      ]

      case MixUtils.cmd(tool, args, stderr_to_stdout: true) do
        {_, 0} -> :ok
        {output, _} -> Mix.raise("Failed to copy source into volume: #{String.trim(output)}")
      end
    end)
  end

  defp sync_work_dir_apple_container(workspace_package, source_package, image) do
    if source_package.artifact_source_files == [] do
      :ok
    else
      sync_work_dir_apple_container_files(workspace_package, source_package, image)
    end
  end

  defp sync_work_dir_apple_container_files(workspace_package, source_package, image) do
    volume = volume_name(workspace_package)

    with_source_manifest(source_package, fn manifest ->
      args =
        [
          "run",
          "--rm",
          "--uid",
          "0",
          "--gid",
          "0"
        ] ++
          volume_mount_args("container", volume, "/workspace") ++
          [
            "--mount",
            "type=bind,source=#{Path.dirname(manifest)},target=/nerves-sync,readonly",
            "--mount",
            "type=bind,source=#{source_package.path},target=/destination",
            "--entrypoint",
            "/bin/sh",
            image,
            "-c",
            sync_script(),
            "nerves-sync",
            "/workspace/#{source_package.app}",
            "/destination",
            "/nerves-sync/#{Path.basename(manifest)}"
          ]

      case MixUtils.cmd("container", args, stderr_to_stdout: true) do
        {output, 0} ->
          print_changed_files(output, source_package)
          :ok

        {output, _} ->
          Mix.raise("Failed to sync files from container volume: #{String.trim(output)}")
      end
    end)
  end

  defp with_source_manifest(package, fun) do
    manifest =
      Path.join(staging_dir(), "nerves-manifest-#{System.unique_integer([:positive])}")

    contents =
      Enum.map(package.artifact_source_files, fn path ->
        [Path.relative_to(path, package.path), 0]
      end)

    try do
      File.write!(manifest, contents)
      fun.(manifest)
    after
      File.rm(manifest)
    end
  end

  defp sync_work_dir_docker_volume(tool, workspace_package, source_package, image) do
    vol = volume_name(workspace_package)

    if source_package.artifact_source_files != [] do
      with_source_manifest(source_package, fn manifest ->
        args = [
          "run",
          "--rm",
          "--user",
          "root",
          "--mount",
          "type=volume,src=#{vol},target=/workspace",
          "--mount",
          "type=bind,src=#{Path.dirname(manifest)},target=/nerves-sync,readonly",
          "--mount",
          "type=bind,src=#{source_package.path},target=/destination",
          "--entrypoint",
          "/bin/sh",
          image,
          "-c",
          sync_script(),
          "nerves-sync",
          "/workspace/#{source_package.app}",
          "/destination",
          "/nerves-sync/#{Path.basename(manifest)}"
        ]

        case MixUtils.cmd(tool, args, stderr_to_stdout: true) do
          {output, 0} ->
            print_changed_files(output, source_package)
            :ok

          {output, _} ->
            Mix.raise("Failed to sync files from container volume: #{String.trim(output)}")
        end
      end)
    end

    :ok
  end

  defp sync_script() do
    ~S"""
    source=$1
    destination=$2
    manifest=$3
    export source destination
    xargs -0 -r -n1 sh -c '
      path=$1
      if [ -L "$source/$path" ]; then
        if [ ! -L "$destination/$path" ] ||
           [ "$(readlink "$source/$path")" != "$(readlink "$destination/$path")" ]; then
          printf "NERVES_SYNC_CHANGED:%s\n" "$path"
        fi
      elif [ ! -e "$destination/$path" ] ||
           ! cmp -s "$source/$path" "$destination/$path" ||
           [ "$(stat -c %a "$source/$path")" != "$(stat -c %a "$destination/$path")" ]; then
        printf "NERVES_SYNC_CHANGED:%s\n" "$path"
      fi
    ' nerves-sync < "$manifest"
    tar -C "$source" --null --verbatim-files-from --files-from="$manifest" \
      -cf /tmp/nerves-sync.tar &&
      tar -C "$destination" --no-same-owner -xf /tmp/nerves-sync.tar
    """
  end

  defp print_changed_files(output, package) do
    output
    |> String.split("\n")
    |> Enum.filter(&String.starts_with?(&1, "NERVES_SYNC_CHANGED:"))
    |> Enum.each(fn "NERVES_SYNC_CHANGED:" <> path -> print_changed_file(package, path) end)
  end

  defp print_changed_file(package, path) do
    path =
      package.path
      |> Path.join(path)
      |> Path.relative_to_cwd()

    MixUtils.info("  #{path}")
  end

  # Buildroot C++ compilation can use 2-4 GB of RAM. Below 3 GB the OOM killer
  # tends to kill cc1plus, producing a misleading "Killed signal terminated
  # program" error. On macOS, podman machine defaults to 2 GB.
  @min_container_memory_kb 3 * 1024 * 1024

  @doc """
  Return a shell script snippet that warns when container RAM is below
  #{div(@min_container_memory_kb, 1024)} MB.

  On macOS, both Docker and Podman run containers inside a VM whose memory
  is capped by the host tool's configuration. Buildroot's C++ compilation
  requires at least 3 GB; below that the OOM killer terminates `cc1plus`
  with a confusing "Killed" message. Running this snippet at the start of
  any container script surfaces the problem immediately.
  """
  @spec memory_check_script() :: String.t()
  def memory_check_script() do
    min_kb = @min_container_memory_kb
    min_mb = div(min_kb, 1024)

    """
    mem_kb=$(awk '/MemTotal/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
    if [ "$mem_kb" -gt 0 ] && [ "$mem_kb" -lt #{min_kb} ]; then
      echo ""
      echo "WARNING: Container only has $((mem_kb / 1024)) MB of RAM (minimum recommended: #{min_mb} MB)."
      echo "If the build fails with 'Killed', increase VM memory:"
      echo "  Podman: podman machine stop && podman machine set --memory 4096 && podman machine start"
      echo "  Docker: Docker Desktop > Settings > Resources > Memory"
      echo ""
      echo "Continuing build in 5 seconds..."
      sleep 5
    fi
    """
    |> String.trim()
  end

  @doc """
  Check whether a container volume exists.
  """
  @spec volume_exists?(String.t()) :: boolean()
  def volume_exists?(name) do
    case System.find_executable(tool()) do
      nil -> false
      _ -> volume_exists_with_tool?(tool(), name)
    end
  end

  @doc """
  List container build volumes matching the Nerves build prefix.
  """
  @spec list_docker_volumes() :: [String.t()]
  def list_docker_volumes() do
    tool = tool()

    case System.find_executable(tool) do
      nil ->
        []

      _ ->
        args =
          if tool == "container",
            do: ["volume", "list", "-q"],
            else: ["volume", "ls", "--filter", "name=nerves-work", "-q"]

        case MixUtils.cmd(tool, args, stderr_to_stdout: true) do
          {output, 0} ->
            output
            |> String.trim()
            |> String.split("\n", trim: true)
            |> Enum.filter(&String.starts_with?(&1, "nerves-work"))

          _ ->
            []
        end
    end
  end

  # Private helpers

  @doc """
  Extract the container ID from `docker create` / `podman create` output.

  The ID is typically the last non-empty line, but there may be image pull
  progress or warnings before it.
  """
  @spec extract_container_id(String.t()) :: String.t()
  def extract_container_id(output) do
    id =
      output
      |> String.split("\n", trim: true)
      |> List.last("")
      |> String.trim()

    if id == "" do
      Mix.raise("Container tool returned an empty container ID. Output: #{String.trim(output)}")
    end

    id
  end
end
