defmodule Saas.Auth.User do
  use Ecto.Schema
  import Ecto.Changeset

  schema "users" do
    field :email,         :string
    field :password_hash, :string
    field :role,          :string, default: "member"
    field :deleted_at,    :utc_datetime_usec
    belongs_to :tenant,  Saas.Tenants.Tenant, type: :binary_id
    timestamps()
  end

  def changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :password_hash, :role, :tenant_id])
    |> validate_required([:email, :password_hash, :tenant_id])
    |> validate_format(:email, ~r/@/)
    |> unique_constraint(:email)
  end
end
