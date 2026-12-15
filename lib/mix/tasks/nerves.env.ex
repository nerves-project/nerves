# SPDX-FileCopyrightText: 2026 Frank Hunleth
#
# SPDX-License-Identifier: Apache-2.0
#
defmodule Mix.Tasks.Nerves.Env do
  @shortdoc "Prints Nerves build environment variables"

  @moduledoc """
  Prints the environment variables managed by the Nerves build plan as
  `NAME=value`, sorted by name. Pass `--keys` to print only the names.

      mix nerves.env
      mix nerves.env --keys

  Set `MIX_QUIET=1` to hide Mix build progress without hiding the variables:

      MIX_QUIET=1 mix nerves.env

  Set `MIX_TARGET` to select the target whose build plan you want to inspect.
  To access these variables from Elixir, use `Nerves.build_env/0`.
  """
  use Mix.Task

  @impl Mix.Task
  def run([]) do
    Nerves.build_env()
    |> Enum.sort()
    |> Enum.each(fn {name, value} -> IO.puts("#{name}=#{value}") end)
  end

  def run(["--keys"]) do
    Nerves.build_env()
    |> Map.keys()
    |> Enum.sort()
    |> Enum.each(&IO.puts/1)
  end

  def run(_args), do: Mix.raise("Usage: mix nerves.env [--keys]")
end
