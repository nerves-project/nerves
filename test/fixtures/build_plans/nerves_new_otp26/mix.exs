defmodule NervesNewOtp26.MixProject do
  use Mix.Project

  @app :nerves_new_otp26
  @version "0.1.0"
  @all_targets [:rpi0]

  # OTP 26 dependencies have issues with parallel make which causes errors that
  # aren't relevant to testing Nerves. This stops the parallel make.
  System.put_env("MAKEFLAGS", "-j1")

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.15",
      listeners: listeners(Mix.target(), Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [{@app, release()}]
    ]
  end

  def application do
    [
      mod: {NervesNewOtp26.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [preferred_targets: [run: :host, test: :host]]
  end

  defp deps do
    [
      {:cover_helper, path: "../../cover_helper", runtime: false},
      {:nerves, path: "../../../..", override: true, runtime: false},
      {:ring_logger, "~> 0.11.0"},
      {:toolshed, "~> 0.5.0"},

      # Allow Nerves.Runtime on host to support development, testing and CI.
      # See config/host.exs for usage.
      {:nerves_runtime, "~> 0.13.12"},

      # Dependencies for all targets except :host
      {:nerves_pack, "~> 0.7.1", targets: @all_targets},

      # Restrict to OTP 26 systems
      {:nerves_system_rpi0, "~> 1.27.0", runtime: false, targets: :rpi0}
    ]
  end

  def release do
    [
      overwrite: true,
      # Erlang distribution is not started automatically.
      # See https://nerves-pack.hexdocs.pm/readme.html#erlang-distribution
      cookie: "#{@app}_cookie",
      include_erts: &Nerves.Release.erts/0,
      steps: [&Nerves.init_release/1, :assemble],
      strip_beams: Mix.env() == :prod or [keep: ["Docs"]]
    ]
  end

  # Uncomment the following line if using Phoenix > 1.8.
  # defp listeners(:host, :dev), do: [Phoenix.CodeReloader]
  defp listeners(_, _), do: []
end
