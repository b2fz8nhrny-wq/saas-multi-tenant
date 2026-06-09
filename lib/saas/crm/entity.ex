defmodule Saas.CRM.Entity do
  use Ecto.Schema
  import Ecto.Changeset

  schema "entities" do
    field :tenant_id,    Ecto.UUID
    field :entity_type, :string
    field :data,         :map
    # FIX: curp_stored y email_stored son columnas GENERATED en PG.
    # NO llevan :virtual — Ecto los lee directamente de la DB.
    field :curp_stored,  :string
    field :email_stored, :string
    field :deleted_at,   :utc_datetime_usec
    timestamps()
  end

  def changeset(entity, attrs) do
    entity
    # FIX: curp_stored / email_stored NO se castean — los genera PG automáticamente.
    |> cast(attrs, [:tenant_id, :entity_type, :data])
    |> validate_required([:tenant_id, :entity_type, :data])
    # FIX: unique_constraint referencia el índice real de DB, no el campo virtual.
    |> unique_constraint([:tenant_id, :curp_stored],
        name: :entities_tenant_id_curp_stored_index)
  end
end
