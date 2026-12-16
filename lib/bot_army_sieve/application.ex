defmodule BotArmySieve.Application do
  use Application

  def start(_type, _args) do
    children = [
      BotArmySieve.Repo,
      BotArmySieve.Sieve,
      BotArmySieve.NATS.Consumer
    ]

    opts = [strategy: :one_for_one, name: BotArmySieve.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
