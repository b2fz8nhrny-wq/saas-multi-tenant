defmodule Saas.Calendar.AvailabilityCache do
  use GenServer
  @table :availability_cache

  def start_link(opts),
    do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @impl true
  def init(_opts) do
    # FIX: check si la tabla ya existe (puede ocurrir si el supervisor reinicia
    # el proceso pero la tabla ETS sigue viva). Esto evita crash en restart.
    unless :ets.whereis(@table) != :undefined do
      :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    end
    {:ok, %{}}
  end

  def get(resource_id, date) do
    case :ets.lookup(@table, {resource_id, date}) do
      [{_, slots}] -> slots
      []           -> []
    end
  end

  def update(resource_id, date, slots) do
    :ets.insert(@table, {{resource_id, date}, slots})
    Phoenix.PubSub.broadcast(Saas.PubSub, "availability:#{resource_id}", {:updated, date, slots})
  end
end
