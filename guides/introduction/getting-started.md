<!--
  SPDX-FileCopyrightText: 2016 Justin Schneck
  SPDX-FileCopyrightText: 2017 Greg Mefford
  SPDX-FileCopyrightText: 2018 Frank Hunleth
  SPDX-FileCopyrightText: 2019 Dean Chouinard
  SPDX-FileCopyrightText: 2022 Masatoshi Nishiguchi
  SPDX-FileCopyrightText: 2023 Andrew Henkel
  SPDX-FileCopyrightText: 2023 Josh Kalderimis
  SPDX-FileCopyrightText: 2025 Marc Lainez
  SPDX-FileCopyrightText: 2025 Ricardo Trindade
  SPDX-License-Identifier: CC-BY-4.0
-->
# Getting Started

## Introduction

Nerves provides tooling and libraries for building software images to run on embedded systems.
It uses the rock-solid [Erlang virtual machine](https://www.erlang.org/),
and brings the happy development experience of Elixir to your micro computers.

While the Nerves project provides base runtime libraries for hardware access and
network configuration, nearly all of the Elixir ecosystem is available.

Nerves uses the Linux kernel to support a large variety of hardware. It is not a
Linux distribution, though, and contains little of what you would find on a
typical embedded Linux system. Instead, it starts the Erlang runtime as one of
the first OS processes and lets Erlang and Elixir take over from there. Not to
fear, if you need something from Linux, Nerves provides a way to use most of the
packages available through [Buildroot](https://buildroot.org).

## Nerves Desktop and Nerves Burner

Looking for the fastest ways to get started with discovering Nerves? Then we highly recommend looking at the [Nerves Desktop](https://github.com/nerves-project/nerves_desktop) GUI or the [Nerves Burner](https://github.com/nerves-project/nerves_burner) commandline. Nerves Desktop uses Nerves Burner behind the scenes and also adds discovery, over-the-air firmware updates, and shell access.

These tools automate many of the steps involved in burning your first MicroSD card. The following pre-built images are available:

- [Nerves Livebook](#nerves-livebook) to run Livebook on your device and play with Elixir in no time
- [Circuits Quickstart](hardware-interfaces.html#elixir-circuits) to learn about controlling leds, and other hardware components with Elixir
- [Nerves Web Kiosk](https://github.com/nerves-web-kiosk/kiosk_demo)

This is what [Nerves Burner](https://github.com/nerves-project/nerves_burner) looks like:

![Nerves burner demo](https://raw.githubusercontent.com/nerves-project/nerves_burner/refs/heads/main/demo.gif)

## Nerves Livebook

A great path to exploring Nerves for the first time is by setting up the
[Nerves Livebook project](https://github.com/nerves-livebook/nerves_livebook).
This allows you to try out the Nerves project on real hardware without needing
to build a project from scratch.

Within minutes, you'll have a Raspberry Pi or Beaglebone running Livebook on top of Nerves.
You'll be able to run code in [Livebook](https://livebook.dev/) and work through
Nerves tutorials from the comfort of your browser.

[Underjord](https://www.youtube.com/c/Underjord) has put together a
[fantastic video](https://www.youtube.com/watch?v=-b5TPb_MwQE)
to help walk-through the entire setup process.

If you'd rather build your own firmware from scratch, make yourself at ease, you're in the right place.

## Development environment

Before you start using Nerves, it is important that you follow the instructions from
the [Installation Guide](installation.html). It will help you get your machine
configured for running Nerves. Come back here when you're done!

## Creating a project

Let's get you set up and through your first `Hello World` moment. If you already have some experience with Nerves, you should skip this section and go straight to the core documentation.

We'll create a Nerves 2 project for the Raspberry Pi Zero 2 W using its 64-bit
system (`rpi0_2`). If you have a different board, use its
[target name](supported-targets.html) here and in the commands that follow.

```bash
mix nerves.new hello_nerves --prerelease --target rpi0_2
```

`--prerelease` selects the Nerves 2 template. The `--target` option limits the
generated project's system dependencies to the board you chose; it doesn't set
`MIX_TARGET` in your shell.

Nerves will generate the required files and directory structure for your application. We'll give more details about them in the [Anatomy of a Nerves project](#anatomy-of-a-nerves-project) section.

A target is the platform for which you build firmware. Nerves packages your
application and the Linux system it runs on into a `.fw` bundle, which you can
burn to a card or upload to a running device. See [Common terms](#common-terms)
for the difference between a firmware bundle and a firmware image.

In the introduction, we mentioned that Nerves uses Linux as its foundation. But we don't use a pre-existing Linux distribution, instead, we use a `build system` to compile only what we need, that is what [Buildroot](https://buildroot.org) is for. It allows us to use just the right amount of Linux software we need to keep our images as small as possible. Don't worry, you don't need to understand how Buildroot works at this point, but in order to be able to continue, you need to know which `Nerves System` you will need for your target.

The `Nerves System` is a pre-compiled Linux Operating System, built with Buildroot, on which you will run your application. But to avoid having to compile our Nerves system each time we build a firmware, we leverage  `pre-compiled Nerves systems`. Assuming you are using Nerves for the first time on a Raspberry Pi, this is the list of Nerves systems for each Pi version (Target):

Target | System | Tag
------ | ------ | ---
Raspberry Pi A+, B, B+ | [nerves_system_rpi](https://github.com/nerves-project/nerves_system_rpi) | `rpi`
Raspberry Pi Zero and Zero W | [nerves_system_rpi0](https://github.com/nerves-project/nerves_system_rpi0) | `rpi0`
Raspberry Pi 2 | [nerves_system_rpi2](https://github.com/nerves-project/nerves_system_rpi2) | `rpi2`
Raspberry Pi 3A and Zero 2 W (32 bits) | [nerves_system_rpi3a](https://github.com/nerves-project/nerves_system_rpi3a) | `rpi3a`
Raspberry Pi 3A and Zero 2 W (64 bits) | [nerves_system_rpi0_2](https://github.com/nerves-project/nerves_system_rpi0_2) | `rpi0_2`
Raspberry Pi 3 B, B+ | [nerves_system_rpi3](https://github.com/nerves-project/nerves_system_rpi3) | `rpi3`
Raspberry Pi 4 | [nerves_system_rpi4](https://github.com/nerves-project/nerves_system_rpi4) | `rpi4`
Raspberry Pi 5 | [nerves_system_rpi5](https://github.com/nerves-project/nerves_system_rpi5) | `rpi5`

> #### One Nerves System can support multiple Pis {: .info}
> Note that some Pi versions or variations share the same system! For instance, you'll need to use `nerves_system_rpi3a` for a Raspberry Pi Zero 2W running at 32 bits and `nerves_system_rpi0_2` for a Raspberry Pi Zero 2W 64 bits, so look carefully to make sure you pick the right system.

> #### What is my device's _MIX_TARGET_? {: .tip}
>
> Visit the [Supported Targets Page](supported-targets.html) for information on what target name to
> use for each of the boards that Nerves supports. The default target is `host`
> unless you specify a different target in your environment. If you are not using a Raspberry Pi to follow this guide, you should go take a look and identify the system you need. What is relevant at this point is what's in the `tag` column.

The target is chosen using a shell environment variable called `MIX_TARGET`. Do not forget to replace the `rpi0_2` in the examples below with the right `tag` for your target.

Fetch the project's dependencies:

```bash
cd hello_nerves
mix deps.get
```

> #### MIX_TARGET Pro tip {: .tip}
>
> It is not mandatory, but you can set the `MIX_TARGET` environment variable once and for all in your current shell using:
>
> `export MIX_TARGET=rpi0_2`
>
> You will have to do this again if you close your terminal or if you open a new one though.
>
> An often used approach is to have two shell windows open: one for running
> commands against your local machine (the `host` target), and one with the desired `MIX_TARGET`
> variable set.
>
> This allows you quick access to use host-based tooling in the former and
> deploy updated firmware from the latter, all without having to modify the
> `MIX_TARGET` variable in your shell.

### Before building firmware

The generated project's `config/target.exs` looks for SSH public keys in
`~/.ssh` and stops the firmware build if it finds none. If you don't already
have a standard Ed25519, ECDSA, or RSA key pair, run this on the build host and
accept the default file location:

```bash
ssh-keygen -t ed25519
```

If your public key is stored under a different name, adjust the key lookup in
`config/target.exs`. Only the public key goes into the firmware.

Now build your first firmware:

```bash
MIX_TARGET=rpi0_2 mix firmware
```

Nerves automatically downloads the compilers and other tools needed to create the firmware. Downloads are cached in `~/.nerves` or under `$XDG_DATA_HOME/nerves` if you have that set.

When the build finishes, Nerves prints a success message and the path to the
`.fw` bundle. For this project, the output looks like this (path shortened):

```plain
Firmware built successfully! 🎉

Now you may install it to a MicroSD card using `mix burn` or upload it to a
device with `mix upload`.
```

It's time to burn our firmware and try it out on our Raspberry Pi! 🔥

Insert your MicroSD card in your computer and run the following command:

```bash
MIX_TARGET=rpi0_2 mix burn
```

> #### Warning - This will wipe any existing data on your card {: .warning}
>
> Nerves will replace any existing partition or data on your MicroSD card. Make sure you save any important data you have on it before burning it with your Nerves firmware.
> You do not need to partition the card before you use it, Nerves takes care of everything for you.
>
> Most MicroSD cards should be suitable, but in case you have issues with your Raspberry Pi booting with it, check if there is not a compatibility issue by reading the [SD Cards](https://www.raspberrypi.com/documentation/computers/getting-started.html#recommended-sd-cards) section of the official documentation and search online for best brands and models for your board.

If Nerves finds a single drive, it asks you to confirm. If it finds several
drives, it lists them and asks you to select one. Check the drive path and
capacity before proceeding. If your card isn't listed, see
[Create a bootable SD card](using-nerves.html#create-a-bootable-sd-card).
With one drive, the prompt looks like:

```plain
Use XX.X GiB memory card found at /dev/sdX? [Yn]
```

Press `Y` or the `Enter` key and after a few seconds or minutes, your card will be burnt with your brand new nerves firmware. You can now insert your MicroSD card in your Raspberry Pi!

Before you boot it, we need to choose a way to connect with it once Nerves is launched. We will describe the easiest method (Ethernet over USB) in this guide, but there is more on the [Connecting to your Nerves Target](connecting-to-a-nerves-target.html) page if you want to take a look at it.

## Connecting to Nerves via USB

The `rpi0_2` system provides [Ethernet over USB](https://en.wikipedia.org/wiki/Ethernet_over_USB).
Connect the Pi's USB data port to your computer. Once the Pi boots, your
computer should see a new network interface with an IP address. If it doesn't,
see [USB data cable](connecting-to-a-nerves-target.html#usb-data-cable).

Once it is booted, you can access your Raspberry Pi with the following command:

```bash
ssh nerves.local
```

Be patient though, as it can take 30 seconds or more at first boot. You can run `ping nerves.local` to know when your Pi is up and running.

The generated project configures Ethernet over USB with
[Vintage Net Direct](https://github.com/nerves-networking/vintage_net_direct).

> #### SSH public keys {: .info}
> You can connect from any computer that has the private key matching an
> authorized public key in the firmware. It doesn't have to be the computer
> that built the firmware. If SSH reports `Permission denied (publickey)`,
> check which key your SSH client is offering.

> #### I can't reach nerves.local {: .warning}
> If for some reason you can't reach `nerves.local`, check your operating system's network settings. You should see a network interface with an IP address starting with `172.31.`. Check the details of that interface and in the `DHCP` settings, check for the `gateway` IP address, this is your target's IP and you can `ssh` to that IP instead of `nerves.local`.

## Connecting to a Nerves target on your network

Once you have Nerves devices running on your network (Ethernet or Wifi), you may want to discover and connect to them without manually tracking IP addresses or their hostnames. The `mix nerves.discover` task makes this easy by automatically finding Nerves devices on your local network using mDNS (multicast DNS).

## Using mix nerves.discover

The discovery task scans your local network for Nerves devices and displays their information in a convenient table format:

```bash
$ mix nerves.discover
Discovering Nerves devices (waiting up to 5000ms)...

NAME         ADDRESSES      SERIAL            PRODUCT     VERSION  PLATFORM  UUID
nerves-0316  192.168.7.128  55e77bfdd5030316  kiosk_demo  0.2.1    rpi5      salute-valley (cbf8c271-2673-51f7-ab08-3de09af404eb)
nerves-8465  192.168.7.48
```

> #### For Linux users {: .tip}
> Linux users should install `avahi-utils` for better discovery results.
> ```bash
> # On Ubuntu/Debian
> sudo apt-get install avahi-utils
> # On Fedora/RHEL
> sudo dnf install avahi-tools
> ```

If you want to know more about `mix nerves.discover`, check the [Discovering Nerves Devices on your network](../core/connecting-to-a-nerves-target.md#discovering-nerves-devices-on-your-network)

## Connecting with HDMI

If you are using an HDMI capable Pi and USB is really not working for you, try to connect it to a screen or a TV and see if it displays the [IEx prompt](#using-iex).

## Using `IEx`

Once you are connected to your target device, an `IEx` prompt will appear with
[`NervesMOTD`](https://nerves-motd.hexdocs.pm/readme.html).
`IEx` is your main entry point to interacting with Elixir, your program, and hardware.

```bash
ssh nerves.local

Interactive Elixir (1.18.3) - press Ctrl+C to exit (type h() ENTER for help)
████▄▄    ▐███
█▌  ▀▀██▄▄  ▐█
█▌  ▄▄  ▀▀  ▐█   N  E  R  V  E  S
█▌  ▀▀██▄▄  ▐█
███▌    ▀▀████
hello_nerves 0.2.0 (40705268-3e85-52b6-7c7a-05ffd33a31b8) arm rpi0_2
  Uptime       : 1 days, 3 hours, 6 minutes and 29 seconds
  Clock        : 2022-08-11 21:44:09 EDT

  Firmware     : Valid (B)               Applications : 57 started
  Memory usage : 87 MB (28%)             Part usage   : 2 MB (0%)
  Hostname     : nerves-mn02             Load average : 0.15 0.12 0.14

  wlan0        : 10.0.0.25/24, 2601:14d:8602:2a0:ba27:ebff:fecb:222a/64, fe80::ba27:ebff:fecb:222a/64
  usb0         : 172.31.36.97/30, fe80::3c43:59ff:fec9:6716/64

Nerves CLI help: https://nerves.hexdocs.pm/iex-with-nerves.html

Toolshed imported. Run h(Toolshed) for more info.
iex(nerves@nerves.local)1>
```

In the IEx prompt type `HelloNerves.hello()`, and you should see your first Elixir application output! 🥳

```elixir
iex> HelloNerves.hello()
:world
```

The [Toolshed](https://toolshed.hexdocs.pm/Toolshed.html) package contains
many useful commands. Enter the following command to display the help for the
[Toolshed](https://toolshed.hexdocs.pm/Toolshed.html) package.

```elixir
iex> h Toolshed
```

Go ahead and try them out to explore your target's runtime environment.

For more info on Nerves-specific use of the IEx prompt, refer to
[IEx with Nerves Page](https://nerves.hexdocs.pm/iex-with-nerves.html).

## Anatomy of a Nerves project

Now that we have managed to boot our Pi with our own firmware, let's see what a Nerves project actually looks like:

```plain
hello_nerves
├── config/
├── lib/
├── mix.exs
├── README.md
├── rel/
│   └── vm.args.eex
├── test/
└── rootfs_overlay/
    └── etc
        └── iex.exs
```

The generated `mix.exs` lists Nerves itself and the system package for the
selected board. Here's an excerpt from the project for `rpi0_2` (other
dependencies are omitted):

```elixir
defp deps do
  [
    {:nerves, "~> 2.0.0-pre.14", runtime: false},
    # ...
    {:nerves_system_rpi0_2, "~> 2.2", runtime: false, targets: :rpi0_2}
  ]
end
```

The system dependency applies when `MIX_TARGET` is `rpi0_2`, not when you
build or test for `host`. Add any other libraries you need in `deps/0`, just as
you would in any Elixir project. The generated `release/0` uses the target
runtime (`Nerves.erts/0`) and prepares the release for firmware assembly
(`Nerves.init_release/1`).

In `application/0`, the `:mod` entry points to `HelloNerves.Application` in
`lib/hello_nerves/application.ex`. Its `start/2` callback starts your
supervision tree, just like any other [Elixir OTP application](https://elixir.hexdocs.pm/Application.html).
The `rootfs_overlay` directory holds files to copy into the device's root
filesystem, such as the generated `etc/iex.exs`.

## Updating your firmware

Working on a Nerves project, you'll find yourself making changes to your application and wanting to try these changes on your target. However, we don't want to always remove the MicroSD card from the target, which means we will update the firmware over the network. Make sure you can [connect to your device with USB](#connecting-to-nerves-via-usb) before following this section.

Something easy we can change is the `hello` function in our `HelloNerves` module located in `lib/hello_nerves.ex`:

```elixir
defmodule HelloNerves do
  # ...
  def hello do
    :world
  end
end
```

Let's just change `:world` to `:nerves` 😉

```elixir
  def hello do
    :nerves
  end
```

Save the file and rebuild the firmware with:

```bash
MIX_TARGET=rpi0_2 mix firmware
```

Since we already have Nerves running on the target which is connected with a USB cable, we can upload our new firmware over the network. We don't need to run `mix burn` anymore.

```bash
MIX_TARGET=rpi0_2 mix upload
```

It will push your new version of the firmware and reboot the target. Once it is accessible again, run `ssh nerves.local`. When you get to the IEx prompt, you should see the following when calling the `hello` function:

```elixir
iex> HelloNerves.hello()
:nerves
```

Congratulations! 🎊 You've just reached your very own Nerves `Hello world` moment and have assimilated all the basic concepts you need to go further. Whether you want to [Run a phoenix app](./user-interfaces.html#phoenix-web-interface), play around with your Pi's [GPIO](./hardware-interfaces.html#elixir-circuits), the world is now your oyster. If at any point in your journey you feel stuck, reach out to the Nerves community through [our communication channels](#community-links). Welcome to Nerves!

## Example projects

If you are interested in exploring other Nerves codebases and projects, you can
check out our [collection of example projects](https://github.com/nerves-project/nerves_examples).

Be sure to set your `MIX_TARGET` environment variable appropriately for the
target hardware you have. Visit the [Supported Targets Page](supported-targets.html) for more
information on what target name to use for the boards that Nerves supports.

The `nerves_examples` repository contains several example projects to get you
started.  The simplest example is Blinky, known as the "Hello World" of hardware
because all it does is blink an LED indefinitely.  If you are ever curious about
project structuring or can't get something running, check out Blinky and run it
on your target to confirm that it works in the simplest case.

```bash
git clone https://github.com/nerves-project/nerves_examples
export MIX_TARGET=rpi0_2
cd nerves_examples/blinky
mix deps.get
mix firmware
mix burn
```

## Common terms

In the following guides, support channels, and forums, you may hear the
following terms being used.

| Term            | Definition |
| --------------- | ---------- |
| host            | The computer on which you are editing source code, compiling, and assembling firmware |
| target          | The platform for which your firmware is built (for example, Raspberry Pi Zero W, Raspberry Pi 4, or Beaglebone Black) |
| toolchain       | The tools required to build code for the target, such as compilers, linkers, binutils, and C runtime |
| system          | A lean Buildroot-based Linux distribution that has been customized and cross-compiled for a particular target |
| firmware bundle | A single file that contains an assembled version of everything needed to burn firmware |
| firmware image  | Built from a firmware bundle and contains the partition table, partitions, bootloader, etc. |

## Community links

Do not hesitate to seek for help if you feel stuck at any point during your journey with Nerves.

- [Nerves Discord](https://discord.gg/7TqSpepHw7)
- [Nerves Forum](https://elixirforum.com/c/elixir-framework-forums/nerves-forum/74)
- [Nerves Meetup](https://www.meetup.com/nerves)
- [Nerves Newsletter](https://underjord.io/nerves-newsletter.html)

## Deploying your firmware

Moved to [Using Nerves](./using-nerves.html#deploying-your-firmware)

### Create the firmware bundle

Moved to [Using Nerves](./using-nerves.html#create-the-firmware-bundle)

### Create a bootable SD card

Moved to [Using Nerves](./using-nerves.html#create-a-bootable-sd-card)

## Connecting to your device

Moved to [Using Nerves](./using-nerves.html#connecting-to-your-device)
