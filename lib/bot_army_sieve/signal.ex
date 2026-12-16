defmodule BotArmySieve.Signal do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :string, autogenerate: false}
  schema "signals" do
    field(:lane, :string)
    field(:first_detected, :utc_datetime_usec)
    field(:last_detected, :utc_datetime_usec)
    field(:hit_count, :integer, default: 0)
    # Low, Medium, High
    field(:current_severity, :string)
    field(:status, :string, default: "Active")

    timestamps()
  end

  def changeset(signal, attrs) do
    signal
    |> cast(attrs, [
      :id,
      :lane,
      :first_detected,
      :last_detected,
      :hit_count,
      :current_severity,
      :status
    ])
    |> validate_required([:id, :lane])
  end
end
