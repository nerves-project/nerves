<!--
  SPDX-FileCopyrightText: 2016 Justin Schneck
  SPDX-FileCopyrightText: 2017 Frank Hunleth
  SPDX-FileCopyrightText: 2017 Greg Mefford
  SPDX-FileCopyrightText: 2017 Jeff Smith
  SPDX-FileCopyrightText: 2017 Xavier Damman
  SPDX-FileCopyrightText: 2020 Jon Carstens
  SPDX-FileCopyrightText: 2022 Masatoshi Nishiguchi
  SPDX-FileCopyrightText: 2022 Rui Lopes
  SPDX-FileCopyrightText: 2023 Dave Purrington
  SPDX-FileCopyrightText: 2024 Cocoa Xu
  SPDX-FileCopyrightText: 2026 Gus Workman
  SPDX-FileCopyrightText: 2026 Matt Ludwigs
  SPDX-License-Identifier: CC-BY-4.0
-->
# Nerves

[![Backers on Open Collective](https://opencollective.com/nerves-project/backers/badge.svg)](#backers)
[![Sponsors on Open Collective](https://opencollective.com/nerves-project/sponsors/badge.svg)](#sponsors)
[![Hex version](https://img.shields.io/hexpm/v/nerves.svg "Hex version")](https://hex.pm/packages/nerves)
[![CircleCI](https://circleci.com/gh/nerves-project/nerves.svg?style=svg)](https://circleci.com/gh/nerves-project/nerves)
[![REUSE status](https://api.reuse.software/badge/github.com/nerves-project/nerves)](https://api.reuse.software/info/github.com/nerves-project/nerves)

## Craft and deploy bulletproof embedded software in Elixir

*This is from the Nerves 2.0 development branch. This branch is ready for Nerves
1.x use cases for Nerves users with a moderate amount of Nerves experience. Please
see [Upgrading from v1.x to
v2.0](guides/advanced/updating-projects.md#updating-from-v1x-to-v20).
Nerves 2.0.0 has not been officially released yet, so it's possible for APIs to
change. Documentation is lagging. If you're even a little unsure, please
continue to use Nerves 1.x releases and the [stable documentation](https://nerves.hexdocs.pm/).*

Nerves provides tooling and libraries for building small, self-contained
software images using the rock-solid [Erlang virtual
machine](https://www.erlang.org/) hardware support of Linux, and happy
development experience of Elixir for microprocessor-based embedded systems.

While the Nerves project provides base runtime libraries for hardware access and
network configuration, nearly all of the Elixir ecosystem is available,
including:

* [Phoenix](https://www.phoenixframework.org/) and
  [LiveView](https://hex.pm/packages/phoenix_live_view) for interactive local
  web user interfaces
* [Elixir Nx](https://hex.pm/packages/nx) for numerical computing and
  machine learning
* [Livebook](https://hex.pm/packages/livebook) for interactive code notebooks on your device
* [Emerge](https://hex.pm/packages/emerge) for declarative on-screen user interfaces
* [Web Kiosk](https://github.com/nerves-web-kiosk/kiosk_demo) for browser-based on-screen user interfaces

Or just keep it simple and use whatever libraries you need from the
[Hex package manager](https://hex.pm/). Nerves only includes what you use so
your embedded software can remain small.

Nerves uses the Linux kernel to support a large variety of hardware. It is not a
Linux distribution, though, and contains little of what you would find on a
typical embedded Linux system. Instead, it starts the Erlang runtime as one of
the first OS processes and lets Erlang and Elixir take over from there. Not to
fear, if you need something from Linux, Nerves provides a way to use most of the
packages available through [Buildroot](https://buildroot.org).

## Nerves Projects

Our project is spread over many repositories in order to focus on a limited
scope per repository.

This repository
(**[nerves-project/nerves](https://github.com/nerves-project/nerves)**) is an
entrance to Nerves and provides the core tooling and documentation.

The Nerves core team maintains the projects in the `nerves-project` organization
with the help of many in the Elixir community. Projects under other GitHub
organizations are maintained by their respective organization, but listed here
since they're so commonly used in conjunction with the core libraries and tools.

### Framework / Core

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[Alarmist](https://hex.pm/packages/alarmist)** | Set, manage, and subscribe to alarms on the BEAM | ![Hex.pm](https://img.shields.io/hexpm/v/alarmist.svg) |
| **[Erlinit](https://github.com/nerves-project/erlinit)** | Replacement for /sbin/init that launches an Erlang/OTP Release | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-project/erlinit?sort=semver) |
| **[Nerves.Bootstrap](https://hex.pm/packages/nerves_bootstrap)** | The Nerves new project generator and low level hooks into Mix | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_bootstrap.svg) |
| **[Nerves.Runtime](https://hex.pm/packages/nerves_runtime)** | Small, general runtime utilities for Nerves devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_runtime.svg) |
| **[NervesPack](https://hex.pm/packages/nerves_pack)** | Initialization setup for Nerves devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_pack.svg) |
| **[NervesSystemBR](https://hex.pm/packages/nerves_system_br)** | Buildroot based build platform for Nerves Systems | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_br.svg) |
| **[RingLogger](https://hex.pm/packages/ring_logger)** | A ring buffer backend for Elixir Logger with IO streaming | ![Hex.pm](https://img.shields.io/hexpm/v/ring_logger.svg) |

### Example projects

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[Circuits Quickstart](https://github.com/elixir-circuits/circuits_quickstart)** | Try out Elixir Circuits with prebuilt Nerves firmware | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/elixir-circuits/circuits_quickstart?sort=semver) |
| **[NervesExamples](https://github.com/nerves-project/nerves_examples)** | Small example programs using Nerves | |
| **[Nerves Livebook](https://github.com/nerves-livebook/nerves_livebook)** | Develop on embedded devices with Livebook and Nerves | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-livebook/nerves_livebook?sort=semver) |

### Hardware

These are the officially supported hardware ports. Many others exist in the
community.

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[NervesSystemBBB](https://hex.pm/packages/nerves_system_bbb)** | Base Nerves system configuration for the BeagleBone-based boards | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_bbb.svg) |
| **[NervesSystemOSD32MP1](https://hex.pm/packages/nerves_system_osd32mp1)** | Base system for Octavo OSD32MP1 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_osd32mp1.svg) |
| **[NervesSystemRPi](https://hex.pm/packages/nerves_system_rpi)** | Base Nerves system configuration for the Raspberry Pi A+ and B+ | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi.svg) |
| **[NervesSystemRPi0](https://hex.pm/packages/nerves_system_rpi0)** | Base Nerves system configuration for the Raspberry Pi Zero and Zero W | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi0.svg) |
| **[NervesSystemRPi0_2](https://hex.pm/packages/nerves_system_rpi0_2)** | Nerves system for the Raspberry Pi Zero 2 W | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi0_2.svg) |
| **[NervesSystemRPi2](https://hex.pm/packages/nerves_system_rpi2)** | Base Nerves system configuration for the Raspberry Pi 2 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi2.svg) |
| **[NervesSystemRPi3](https://hex.pm/packages/nerves_system_rpi3)** | Base Nerves system configuration for the Raspberry Pi 3 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi3.svg) |
| **[NervesSystemRPi3A](https://hex.pm/packages/nerves_system_rpi3a)** | Nerves system for the Raspberry Pi 3 Model A+ w/ gadget mode and Raspberry Pi Zero 2 W | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi3a.svg) |
| **[NervesSystemRPi4](https://hex.pm/packages/nerves_system_rpi4)** | Base Nerves system configuration for the Raspberry Pi 4 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi4.svg) |
| **[NervesSystemRPi5](https://hex.pm/packages/nerves_system_rpi5)** | Base Nerves system configuration for the Raspberry Pi 5 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_rpi5.svg) |
| **[NervesSystemVultr](https://hex.pm/packages/nerves_system_vultr)** | Experimental configuration for a Vultr cloud server | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_vultr.svg) |
| **[NervesSystemX86_64](https://hex.pm/packages/nerves_system_x86_64)** | Generic Nerves system configuration x86_64 based hardware | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_x86_64.svg) |
| **[NervesSystemGrisp2](https://hex.pm/packages/nerves_system_grisp2)** | Base Nerves system configuration for the GRiSP 2 | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_grisp2.svg) |
| **[NervesSystemMangoPiMQPro](https://hex.pm/packages/nerves_system_mangopi_mq_pro)** | Base Nerves system configuration for the MangoPi MQ-Pro | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_mangopi_mq_pro.svg) |
| **[NervesSystemQemuAarch64](https://hex.pm/packages/nerves_system_qemu_aarch64)** | Base Nerves system configuration for the QEMU ARM system emulator | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_qemu_aarch64.svg) |
| **[NervesSystemNPiIMX6ULL](https://hex.pm/packages/nerves_system_npi_imx6ull)** | Nerves system for the NPi i.MX6ULL | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_npi_imx6ull.svg) |
| **[NervesSystemTrellis](https://hex.pm/packages/nerves_system_trellis)** | Nerves system for Trellis-based devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_trellis.svg) |

### Kiosk systems

| Name | Description | Release |
| --- | --- | --- |
| **[kiosk_system_qemu_aarch64](https://hex.pm/packages/kiosk_system_qemu_aarch64)** | Web kiosk system for QEMU ARM64 | ![Hex.pm](https://img.shields.io/hexpm/v/kiosk_system_qemu_aarch64.svg) |
| **[kiosk_system_rpi4](https://hex.pm/packages/kiosk_system_rpi4)** | Web kiosk system for Raspberry Pi 4 | ![Hex.pm](https://img.shields.io/hexpm/v/kiosk_system_rpi4.svg) |
| **[kiosk_system_rpi5](https://hex.pm/packages/kiosk_system_rpi5)** | Web kiosk system for Raspberry Pi 5 | ![Hex.pm](https://img.shields.io/hexpm/v/kiosk_system_rpi5.svg) |

### Networking

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[VintageNet](https://hex.pm/packages/vintage_net)** | Network configuration and management for Nerves | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net.svg) |
| **[VintageNetWiFi](https://hex.pm/packages/vintage_net_wifi)** | WiFi networking for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_wifi.svg) |
| **[VintageNetDirect](https://hex.pm/packages/vintage_net_direct)** | Direct network connection support for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_direct.svg) |
| **[VintageNetEthernet](https://hex.pm/packages/vintage_net_ethernet)** | Ethernet support for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_ethernet.svg) |
| **[VintageNetMobile](https://hex.pm/packages/vintage_net_mobile)** | Mobile connection support for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_mobile.svg) |
| **[VintageNetQMI](https://hex.pm/packages/vintage_net_qmi)** | VintageNet technology support for QMI mobile connections | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_qmi.svg) |
| **[VintageNetWireGuard](https://hex.pm/packages/vintage_net_wireguard)** | Wireguard VPN support | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_wireguard.svg) |
| **[VintageNetBridge](https://hex.pm/packages/vintage_net_bridge)** | Bridge networking for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_bridge.svg) |
| **[VintageNetWizard](https://hex.pm/packages/vintage_net_wizard)** | Wi-Fi setup wizard for VintageNet | ![Hex.pm](https://img.shields.io/hexpm/v/vintage_net_wizard.svg) |
| **[MdnsLite](https://hex.pm/packages/mdns_lite)** | Multicast DNS implementation in Elixir | ![Hex.pm](https://img.shields.io/hexpm/v/mdns_lite.svg) |
| **[NervesDiscovery](https://hex.pm/packages/nerves_discovery)** | Discover Nerves devices using mDNS | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_discovery.svg) |
| **[OneDHCPD](https://hex.pm/packages/one_dhcpd)** | DHCP server that serves a single address | ![Hex.pm](https://img.shields.io/hexpm/v/one_dhcpd.svg) |
| **[QMI](https://hex.pm/packages/qmi)** | Elixir interface for Qualcomm modems | ![Hex.pm](https://img.shields.io/hexpm/v/qmi.svg) |

### Hardware access

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[Circuits.GPIO](https://hex.pm/packages/circuits_gpio)** | Use GPIOs in Elixir | ![Hex.pm](https://img.shields.io/hexpm/v/circuits_gpio.svg) |
| **[Circuits.I2C](https://hex.pm/packages/circuits_i2c)** | Use I2C in Elixir | ![Hex.pm](https://img.shields.io/hexpm/v/circuits_i2c.svg) |
| **[Circuits.SPI](https://hex.pm/packages/circuits_spi)** | Communicate over SPI from Elixir | ![Hex.pm](https://img.shields.io/hexpm/v/circuits_spi.svg) |
| **[Circuits.UART](https://hex.pm/packages/circuits_uart)** | Discover and use UARTs and serial ports in Elixir | ![Hex.pm](https://img.shields.io/hexpm/v/circuits_uart.svg) |
| **[Delux](https://hex.pm/packages/delux)** | Use LEDs as a user interface | ![Hex.pm](https://img.shields.io/hexpm/v/delux.svg) |
| **[InputEvent](https://hex.pm/packages/input_event)** | Read Linux input events | ![Hex.pm](https://img.shields.io/hexpm/v/input_event.svg) |
| **[Pinout](https://hex.pm/packages/pinout)** | Pinouts for embedded devices | ![Hex.pm](https://img.shields.io/hexpm/v/pinout.svg) |

### Timekeeping

| Name | Description | Release |
| --- | --- | --- |
| **[NervesTime](https://hex.pm/packages/nerves_time)** | Keep time in sync on Nerves devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_time.svg) |
| **[NervesTimeZones](https://hex.pm/packages/nerves_time_zones)** | Time zones for Nerves | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_time_zones.svg) |
| **[Zoneinfo](https://hex.pm/packages/zoneinfo)** | Elixir time zone support using OS zoneinfo files | ![Hex.pm](https://img.shields.io/hexpm/v/zoneinfo.svg) |

### SSH and Shell

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[NervesMOTD](https://hex.pm/packages/nerves_motd)** | Message of the day for Nerves devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_motd.svg) |
| **[NervesSSH](https://hex.pm/packages/nerves_ssh)** | Manage an SSH daemon and subsystems on Nerves devices | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_ssh.svg) |
| **[SSHSubsystemFwup](https://hex.pm/packages/ssh_subsystem_fwup)** | Erlang SSH Subsystem for Nerves firmware updates | ![Hex.pm](https://img.shields.io/hexpm/v/ssh_subsystem_fwup.svg) |
| **[Toolshed](https://hex.pm/packages/toolshed)** | A toolshed of shell-like IEx helpers | ![Hex.pm](https://img.shields.io/hexpm/v/toolshed.svg) |
| **[Nerves MCP](https://hex.pm/packages/nerves_mcp)** | Connect AI assistants to Nerves devices over serial or SSH | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_mcp.svg) |
| **[InteractiveCmd](https://hex.pm/packages/interactive_cmd)** | Run interactive shell commands from the BEAM | ![Hex.pm](https://img.shields.io/hexpm/v/interactive_cmd.svg) |

### Toolchain

Nerves provides a C/C++ cross-toolchain to ensure consistency builds on all
supported host platforms. These are built using
[crosstool-ng](https://github.com/crosstool-ng/crosstool-ng) and are similar to
other GCC toolchains.

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
|  **[nerves_toolchain_aarch64_nerves_linux_gnu](https://hex.pm/packages/nerves_toolchain_aarch64_nerves_linux_gnu)** | 64-bit ARM toolchain | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_aarch64_nerves_linux_gnu.svg) |
|  **[nerves_toolchain_armv5_nerves_linux_musleabi](https://hex.pm/packages/nerves_toolchain_armv5_nerves_linux_musleabi)** | 32-bit ARM toolchain for older ARM processors | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_armv5_nerves_linux_musleabi.svg) |
|  **[nerves_toolchain_armv6_nerves_linux_gnueabihf](https://hex.pm/packages/nerves_toolchain_armv6_nerves_linux_gnueabihf)** | 32-bit ARM toolchain for Raspberry Pi A, B, and Zero | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_armv6_nerves_linux_gnueabihf.svg) |
|  **[nerves_toolchain_armv7_nerves_linux_gnueabihf](https://hex.pm/packages/nerves_toolchain_armv7_nerves_linux_gnueabihf)** | 32-bit ARM toolchain for most 32-bit ARMs | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_armv7_nerves_linux_gnueabihf.svg) |
|  **[nerves_toolchain_i586_nerves_linux_gnu](https://hex.pm/packages/nerves_toolchain_i586_nerves_linux_gnu)** | 32-bit Intel x86 toolchain | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_i586_nerves_linux_gnu.svg) |
|  **[nerves_toolchain_mipsel_nerves_linux_musl](https://hex.pm/packages/nerves_toolchain_mipsel_nerves_linux_musl)** | 32-bit MIPS toolchain | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_mipsel_nerves_linux_musl.svg) |
|  **[nerves_toolchain_riscv64_nerves_linux_gnu](https://hex.pm/packages/nerves_toolchain_riscv64_nerves_linux_gnu)** | 64-bit RISC-V toolchain | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_riscv64_nerves_linux_gnu.svg) |
|  **[nerves_toolchain_x86_64_nerves_linux_musl](https://hex.pm/packages/nerves_toolchain_x86_64_nerves_linux_musl)** | 64-bit x86 toolchain using the musl libc | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_x86_64_nerves_linux_musl.svg) |
|  **[nerves_toolchain_x86_64_nerves_linux_gnu](https://hex.pm/packages/nerves_toolchain_x86_64_nerves_linux_gnu)** | 64-bit x86 toolchain using GNU libc | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_x86_64_nerves_linux_gnu.svg) |
| **[nerves_toolchain_aarch64_nerves_linux_musl](https://hex.pm/packages/nerves_toolchain_aarch64_nerves_linux_musl)** | 64-bit ARM toolchain using musl | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_aarch64_nerves_linux_musl.svg) |
| **[nerves_toolchain_armv7_nerves_linux_musleabihf](https://hex.pm/packages/nerves_toolchain_armv7_nerves_linux_musleabihf)** | 32-bit ARMv7 hard-float toolchain using musl | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_armv7_nerves_linux_musleabihf.svg) |
| **[nerves_toolchain_riscv64_nerves_linux_musl](https://hex.pm/packages/nerves_toolchain_riscv64_nerves_linux_musl)** | 64-bit RISC-V toolchain using musl | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_toolchain_riscv64_nerves_linux_musl.svg) |

### Miscellaneous

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[boardid](https://github.com/nerves-project/boardid)** | Print out a platform-specific board serial number | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-project/boardid?sort=semver) |
| **[NervesFWLoaders](https://github.com/nerves-project/nerves_fw_loaders)** | A collection of firmware loaders for boards with internal storage | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-project/nerves_fw_loaders?sort=semver) |
| **[NervesHeart](https://github.com/nerves-project/nerves_heart)** | Erlang heartbeat support for Nerves | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-project/nerves_heart?sort=semver) |
| **[RamoopsLogger](https://hex.pm/packages/ramoops_logger)** | Send Elixir logs to Linux ramoops | ![Hex.pm](https://img.shields.io/hexpm/v/ramoops_logger.svg) |
| **[Shoehorn](https://hex.pm/packages/shoehorn)** | Help handle OTP application failures and start order | ![Hex.pm](https://img.shields.io/hexpm/v/shoehorn.svg) |
| **[UBootEnv](https://hex.pm/packages/uboot_env)** | Read and write to U-Boot environment blocks | ![Hex.pm](https://img.shields.io/hexpm/v/uboot_env.svg) |

### Upcoming

These projects are new or experimental and are in various stages of being ready
to promote to the above categories.

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[NervesLogging](https://hex.pm/packages/nerves_logging)** | Route system log messages through the Elixir logger | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_logging.svg) |
| **[NervesUEvent](https://hex.pm/packages/nerves_uevent)** | Simple UEvent monitor for detecting hardware and automatically loading drivers | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_uevent.svg) |
| **[PropertyTable](https://hex.pm/packages/property_table)** | In-memory key-value store with subscriptions | ![Hex.pm](https://img.shields.io/hexpm/v/property_table.svg) |
| **[nerves_initramfs](https://github.com/nerves-project/nerves_initramfs)** | An initramfs for early boot handling of Nerves devices | ![GitHub release (latest SemVer)](https://img.shields.io/github/v/release/nerves-project/nerves_initramfs?sort=semver) |
| **[nerves_system_linter](https://hex.pm/packages/nerves_system_linter)** | Mix task to check Nerves system configuration files | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_system_linter.svg) |
| **[nerves_systems](https://github.com/nerves-project/nerves_systems)** | Build scripts for maintaining multiple repositories | _unreleased_ |

<details>
<summary><b>See outdated/inactive projects...</b></summary><br />

| Name | Description | Release |
| -------------------------: | :------------------------------------------------------------------------------------------ | :-------------------------------------------------------- |
| **[nerves_leds](https://hex.pm/packages/nerves_leds)** | Functions to drive LEDs on embedded systems | ![Hex.pm](https://img.shields.io/hexpm/v/nerves_leds.svg) |
| **[system_registry](https://hex.pm/packages/system_registry)** | Serial nested term storage and dispatch registry | ![Hex.pm](https://img.shields.io/hexpm/v/system_registry.svg) |
| **[system_registry_term_storage](https://hex.pm/packages/system_registry_term_storage)** | Simple term storage for SystemRegistry | ![Hex.pm](https://img.shields.io/hexpm/v/system_registry_term_storage.svg) |
| **[nerves_system_test](https://github.com/nerves-project/nerves_system_test)** | | |
| **[nerves_test_server](https://github.com/nerves-project/nerves_test_server)** | | |

There is also a gravesite for old Nerves libraries at
https://github.com/nerves-project-attic.

</details>

## Host Requirements

* macOS 15.3.2+ (Sequoia and later)
* 64-bit Linux (tested on Debian / Ubuntu / Redhat / CentOS / Arch)
* Windows 11 with [Windows Subsystem for Linux 2](https://learn.microsoft.com/en-us/windows/wsl/install)
* Elixir 1.17 or later (see the installation guide for supported version pairs)
* Erlang/OTP 27 or later, with the same OTP major version as your Nerves system

See the [Installation guide](guides/introduction/installation.md) for software
dependencies and the recommended Erlang/OTP and Elixir versions for the quickstart.

## Quick-Reference

### Generating a New Nerves Application

After following the [Installation guide](guides/introduction/installation.md),
use `--prerelease` to generate a Nerves 2 project. Replace `rpi0_2` with the
[target](guides/core/supported-targets.md) for your board.

```bash
mix nerves.new my_app --prerelease --target rpi0_2
cd my_app
```

### Building Firmware

Make sure you have an [SSH public key](guides/introduction/getting-started.md#before-building-firmware)
before building for your device.

```bash
mix deps.get      # Fetch the dependencies
export MIX_TARGET=rpi0_2
mix firmware      # Cross-compile dependencies and create a .fw file
mix burn          # Burn firmware to an inserted SD card
```

**Note:** On Linux, `mix burn` uses `sudo` if it needs permission to write to
the microSD card. You may be asked for a password.

## Nerves 2 docs

[Installation](guides/introduction/installation.md)

[Getting Started](guides/introduction/getting-started.md)

[Frequently-Asked Questions](guides/core/faq.md)

[Systems](guides/advanced/systems.md)

[Targets](guides/core/supported-targets.md)

[User Interfaces](guides/core/user-interfaces.md)

[Advanced Configuration](guides/advanced/advanced-configuration.md)

[Compiling non-BEAM code](guides/advanced/compiling-non-beam-code.md)

[Customizing Systems](guides/advanced/customizing-systems.md)

## Contributors

This project exists thanks to all the people who contribute.
<a href="https://github.com/nerves-project/nerves/graphs/contributors"><img src="https://opencollective.com/nerves-project/contributors.svg?width=890" /></a>

Please see our [Contributing Guide](https://github.com/nerves-project/.github/blob/main/CONTRIBUTING.md) for details on how you can
contribute in various ways.

## Metal Level Sponsors

Metal level sponsors are companies that allow core team members to maintain and
extend Nerves for a portion of each work week. Nerves is not a product of any
one company. We also have a soft spot for supporting makers and hobbyists using
the BEAM, and it would be difficult to do this without them.

<a href="https://www.smartrent.com" target="_blank"><img width="200" height="100" src="https://nerves-project.org/img/SmartRent_logo.png"></a>

<a href="https://www.redwirelabs.com/" target="_blank"><img width="250" src="https://nerves-project.org/img/Redwire_logo.png"></a>

<a href="https://www.binarynoggin.com" target="_blank"><img width="250" src="https://nerves-project.org/img/BinaryNoggin_logo.png"></a>

[[Become a metal level sponsor]](http://nerves-project.org/sponsors)

## OpenCollective Backers

Thank you to all our monetary backers! Hardware costs money and without support,
we wouldn't be able to support nearly as many devices. 🙏 [[Become a
backer](https://opencollective.com/nerves-project#backer)]

<a href="https://opencollective.com/nerves-project#backers" target="_blank"><img src="https://opencollective.com/nerves-project/backers.svg?width=890"></a>

## OpenCollective Sponsors

Support this project by becoming a sponsor. Your logo will show up here with a link to your website. [[Become a sponsor](https://opencollective.com/nerves-project#sponsor)]

<a href="https://opencollective.com/nerves-project/sponsor/0/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/0/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/1/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/1/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/2/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/2/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/3/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/3/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/4/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/4/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/5/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/5/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/6/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/6/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/7/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/7/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/8/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/8/avatar.svg"></a>
<a href="https://opencollective.com/nerves-project/sponsor/9/website" target="_blank"><img src="https://opencollective.com/nerves-project/sponsor/9/avatar.svg"></a>

Copyright (C) 2015-2021 by the Nerves Project developers <nerves@nerves-project.org>
