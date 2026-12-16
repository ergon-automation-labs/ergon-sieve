defmodule BotArmySieve.Sieve do
  use GenServer
  require Logger

  alias BotArmySieve.Repo
  alias BotArmySieve.Signal

  @thresholds %{low: 1, medium: 3, high: 5}

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def init(opts) do
    {:ok, %{}}
  end

  def handle_info({:insight, insight}, state) do
    sig_id = insight["signal_id"]
    lane = insight["lane"]

    if sig_id && lane do
      case upsert_signal(sig_id, lane) do
        {:ok, signal} ->
          count = signal.hit_count
          Logger.info("Signal #{sig_id} recorded. Hit count: #{count}")

          cond do
            count == @thresholds.medium ->
              Logger.info("📢 [MEDIUM] Signal #{sig_id} promoted to Daily Digest.")

            count == @thresholds.high ->
              Logger.info("🚨 [HIGH] Signal #{sig_id} promoted to SOVEREIGN ALERT!")
              publish_sovereign_alert(insight)

            true ->
              :ok
          end

        {:error, reason} ->
          Logger.error("Failed to upsert signal #{sig_id}: #{inspect(reason)}")
      end
    else
      Logger.warning("Insight missing signal_id or lane: #{inspect(insight)}")
    end

    {:ok, state}
  end

  defp upsert_signal(sig_id, lane) do
    now = DateTime.utc_now()

    case Repo.get(Signal, sig_id) do
      nil ->
        %Signal{}
        |> Signal.changeset(%{
          id: sig_id,
          lane: lane,
          first_detected: now,
          last_detected: now,
          hit_count: 1
        })
        |> Repo.insert()

      signal ->
        signal
        |> Signal.changeset(%{
          last_detected: now,
          hit_count: signal.hit_count + 1
        })
        |> Repo.update()
    end
  end

  defp publish_sovereign_alert(insight) do
    alert = %{
      "type" => "SOVEREIGN_SIGNAL",
      "signal_id" => insight["signal_id"],
      "insight" => insight,
      "timestamp" => DateTime.utc_now() |> DateTime.to_iso8601(),
      "action" => "SUMMON_AGENT"
    }

    # In a real bot, we use the Connection via a shared utility or the current connection.
    # For now, we use the LibraryRuntime's NATS bridge if available, or a simple pub.
    # Let's assume the Consumer will handle the pub or we can call the Connection.
    case GenServer.call(BotArmyLibraryRuntime.NATS.Connection, :get_connection) do
      {:ok, conn} ->
        Gnat.pub(conn, "intelligence.signals.sovereign", Jason.encode!(alert))
        Logger.info("Published Sovereign Alert for #{insight["signal_id"]}")

      {:error, reason} ->
        Logger.error("Could not publish Sovereign Alert: #{inspect(reason)}")
    end
  end
end
