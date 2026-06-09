defmodule Saas.Repo do
  use Ecto.Repo,
    otp_app: :saas,
    adapter: Ecto.Adapters.Postgres
end
