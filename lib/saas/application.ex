defmodule Saas.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # DB
      Saas.Repo,

      # PubSub
      {Phoenix.PubSub, name: Saas.PubSub},

      # FIX: AvailabilityCache supervisado correctamente
      # Si crashea, el supervisor lo reinicia y ETS se re-crea
      Saas.Calendar.AvailabilityCache,

      # Web endpoint
      SaasWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Saas.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    SaasWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
