<!--
  SPDX-FileCopyrightText: 2016 Frank Hunleth
  SPDX-FileCopyrightText: 2016 Justin Schneck
  SPDX-FileCopyrightText: 2017 Greg Mefford
  SPDX-FileCopyrightText: 2018 Nick Veys
  SPDX-FileCopyrightText: 2020 Connor Rigby
  SPDX-FileCopyrightText: 2020 J Allen
  SPDX-FileCopyrightText: 2020 Kian-Meng, Ang
  SPDX-FileCopyrightText: 2020 Petrus Janse van Rensburg
  SPDX-FileCopyrightText: 2020 aguirrem
  SPDX-FileCopyrightText: 2022 Jason Johnson
  SPDX-FileCopyrightText: 2022 Travis Graham
  SPDX-FileCopyrightText: 2023 Joel Shprentz
  SPDX-FileCopyrightText: 2023 Matteo Briani
  SPDX-FileCopyrightText: 2024 Emmanuel Ferdman
  SPDX-FileCopyrightText: 2024 Jon Carstens
  SPDX-FileCopyrightText: 2026 Henrik Rasmussen
  SPDX-License-Identifier: CC-BY-4.0
-->
# Installation

Nerves requires a number of programs on your system to work. These include
Erlang, Elixir, and a few tools for packaging firmware images. Nerves runs on
macOS, 64-bit Linux, and Windows 11 with Windows Subsystem for Linux 2 (WSL2).
If you have issues after following the steps below, please search or open a
topic in the [Nerves category on the Elixir Forum](https://elixirforum.com/c/nerves-forum/74).

Start with the instructions for your platform, then follow [fwup](#fwup) and
[All platforms](#all-platforms).

## macOS

On macOS 15.3.2 or later, the easiest installation route is to use
[Homebrew](https://brew.sh).
Just run the following:

```bash
brew update
brew install fwup squashfs coreutils xz pkg-config
```

If you've already installed Erlang and Elixir using Homebrew, make sure your
shell picks up the versions from your tool manager when you get to
[All platforms](#all-platforms). Use `elixir --version` to check.

Optionally, if you want to build custom Nerves systems, you'll also need to
install [Apple Container](https://github.com/apple/container) or [Docker for Mac](https://www.docker.com/docker-mac).

If installing Docker for Mac, you will want to adjust the resource limits imposed on Docker, to allow it to successfully compile more complicated custom systems.
Click the Docker icon in the top menu bar, then click Preferences > Advanced and
allow Docker to use all of your CPUs and as much RAM as you think is reasonable
for your machine (at least 6 GB). The more resources it has access to, the
faster you can compile a custom Nerves system.

## Windows

On Windows 11, follow the [WSL2 installation instructions](https://learn.microsoft.com/en-us/windows/wsl/install)
and install a Linux distribution. We recommend Ubuntu. In your WSL shell,
follow the [Linux](#linux) instructions below.

You also need `fwup.exe` on the Windows side. If you use
[Chocolatey](https://chocolatey.org/install), run the following from PowerShell:

```powershell
choco install fwup /y
```

Nerves builds firmware with Linux `fwup` and writes it to SD cards with Windows
`fwup.exe`. Both must meet the version requirement below and be available from
your WSL shell.

## Linux

First, install a few packages.

<!-- tabs-open -->
### Ubuntu and Debian

```bash
sudo apt update
sudo apt install build-essential automake autoconf git squashfs-tools pkg-config curl libmnl-dev libnl-genl-3-dev libssl-dev libncurses-dev help2man libconfuse-dev libarchive-dev file unzip libgnutls28-dev libcrypt-dev
```

### Fedora

```bash
sudo dnf install @development-tools automake autoconf git squashfs-tools pkgconf-pkg-config curl libmnl-devel openssl-devel ncurses-devel help2man libconfuse-devel libarchive-devel
```

### Arch

```bash
yay -S base-devel ncurses5-compat-libs git squashfs-tools curl wget bc cpio
```

### NixOS

Create a `shell.nix` file with the following contents:

```nix
{ pkgs ? import <nixpkgs> {} }:

with pkgs;

mkShell {
  name = "nervesShell";
  buildInputs = [
    autoconf
    automake
    curl
    fwup
    git
    pkgs.beam29Packages.erlang
    pkgs.beam29Packages.elixir_1_20
    pkgs.beam29Packages.rebar3
    squashfsTools
    pkg-config
    which  # used by the Makefiles of some Nerves dependencies
  ] ++ lib.optionals stdenv.hostPlatform.isDarwin [
    coreutils-prefixed  # provides gstat, which Nerves needs on macOS
  ];
}
```

Use `nix-shell shell.nix` to start a shell with all the Nerves dependencies
needed for building firmware.

> #### Warning - Requires nixpkgs 26.05 or newer {: .warning}
>
> Package names are based on nixpkgs 26.05 or newer (or `nixpkgs-unstable`).
> If some packages aren't found, run `nix-channel --update` (you may need to run this
> with sudo) or switch to a newer channel.

If instead, you'd like to install the dependencies on your host system, you can
include the same packages listed under `buildInputs` in the
`environment.systemPackages` section of your NixOS `configuration.nix` file.
<!-- tabs-close -->

If these instructions aren't accurate, please consider [sending us an improvement to this
page](https://github.com/nerves-project/nerves/blob/main/guides/introduction/installation.md).

## fwup

Nerves 2 requires `fwup` version **1.12 or later in the 1.x series** (`~> 1.12`).
If your platform instructions didn't already install it, install
[asdf](https://asdf-vm.com/) or [mise](https://mise.jdx.dev/) first, then use
one of the recipes below. You can also install [fwup](https://github.com/fwup-home/fwup)
from source.

With `asdf`:

```bash
asdf plugin add fwup https://github.com/fwup-home/asdf-fwup.git
asdf install fwup latest
asdf set -u fwup latest
```

With `mise`:

```bash
mise plugin install fwup https://github.com/fwup-home/asdf-fwup.git
mise use -g fwup@latest
```

Run `fwup --version` to check your installation. On WSL2, also run
`fwup.exe --version` from your WSL shell and check that both meet the same
requirement. If the Windows package is too old, check the
[fwup releases](https://github.com/fwup-home/fwup/releases).

For targets with a SquashFS root filesystem, use **SquashFS tools 4.5 or
later**. Run `command -v sqfstar` to verify that the executable Nerves uses is
on your `PATH`. On macOS, the Homebrew `squashfs` package provides it; most
Linux distributions call the package `squashfs-tools`.

## All platforms

Install Erlang/OTP and Elixir with [asdf](https://asdf-vm.com/) or
[mise](https://mise.jdx.dev/). Follow your tool manager's setup instructions
first if you haven't installed it yet. If you're using the Nix shell above,
skip the tool manager commands and continue with the Mix tools below.

> #### Debian/Ubuntu {: .tip}
>
> If on Debian or Ubuntu, you'll want to install `wx` before installing Erlang.
> Run the command based on your system:
>
> * Ubuntu < 20.04: `sudo apt install libwxgtk3.0-dev`
> * Ubuntu >= 20.04: `sudo apt install libwxgtk3.0-gtk3-dev`
> * Arch based systems: `yay -S wxgtk2 fop jdk-openjdk unzip`

> #### Different Erlang/Elixir versions {: .tip}
>
> Nerves 2 requires Erlang/OTP 27 or later. The host Erlang/OTP major version
> must match the one in your Nerves system, and your Elixir build must be
> compiled for that same OTP major. The examples below use OTP 29 and Elixir
> 1.20 for the Getting Started project. If you choose a different target or
> system version, check that system's release notes for its OTP version.

<!-- tabs-open -->

### asdf

```sh
asdf plugin add erlang
asdf plugin add elixir

asdf install erlang 29.1.3
asdf install elixir 1.20.5-otp-29
asdf set -u erlang 29.1.3
asdf set -u elixir 1.20.5-otp-29
```

### mise

```sh
mise use -g erlang@29.1.3
mise use -g elixir@1.20.5-otp-29
```

> #### Auto plugin install {: .tip}
>
> `mise` automatically installs the needed plugin. If it does not work for
> some reason, you can also manually install with:
>
> ```sh
> mise plugin install erlang
> mise plugin install elixir
> ```

<!-- tabs-close -->

It is important to update the versions of `hex` and `rebar3` used by Elixir,
**even if you already had Elixir installed**.

```bash
mix local.hex
mix local.rebar
```

If you have your own version of `rebar3` in your path, be sure that it is
up-to-date.

Install Nerves Bootstrap. It sets up Mix for cross-compilation and provides
the `mix nerves.new` project generator.

```bash
mix archive.install hex nerves_bootstrap
```

Continue with [Getting Started](getting-started.html).
