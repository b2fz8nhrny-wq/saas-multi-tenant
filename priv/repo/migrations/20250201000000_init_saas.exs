defmodule Saas.Repo.Migrations.InitSaaS do
  use Ecto.Migration

  def up do
    execute "CREATE EXTENSION IF NOT EXISTS pg_trgm"
    execute "CREATE EXTENSION IF NOT EXISTS btree_gist"

    # ── Tenants ──────────────────────────────────────────────────────
    create table(:tenants, primary_key: false) do
      add :id,         :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :name,       :string, null: false
      add :subdomain,  :string, null: false
      add :config,     :jsonb,  default: "{}"
      add :deleted_at, :utc_datetime_usec
      timestamps()
    end
    create unique_index(:tenants, [:subdomain])

    # ── Entities particionadas ────────────────────────────────────────
    execute """
    CREATE TABLE entities (
        id          UUID    DEFAULT gen_random_uuid(),
        tenant_id   UUID    NOT NULL,
        entity_type VARCHAR(100) NOT NULL,
        data        JSONB   NOT NULL,
        curp_stored TEXT    GENERATED ALWAYS AS (data->>'curp')  STORED,
        email_stored TEXT   GENERATED ALWAYS AS (data->>'email') STORED,
        inserted_at TIMESTAMPTZ DEFAULT NOW(),
        updated_at  TIMESTAMPTZ,
        deleted_at  TIMESTAMPTZ,
        PRIMARY KEY (id, tenant_id)
    ) PARTITION BY HASH (tenant_id)
    """

    for i <- 0..3 do
      execute "CREATE TABLE entities_#{i} PARTITION OF entities
               FOR VALUES WITH (MODULUS 4, REMAINDER #{i})"
    end

    # FIX: índices parciales + unique real en curp por tenant
    create index(:entities, [:tenant_id, :curp_stored],
      where: "deleted_at IS NULL", unique: true)
    create index(:entities, [:tenant_id, :email_stored],
      where: "deleted_at IS NULL")

    # ── Audit log: 12 particiones + DEFAULT ──────────────────────────
    execute """
    CREATE TABLE audit_log (
        id         BIGSERIAL,
        tenant_id  UUID NOT NULL,
        table_name TEXT,
        record_id  UUID,
        old_data   JSONB,
        new_data   JSONB,
        changed_by UUID,
        changed_at TIMESTAMPTZ DEFAULT NOW()
    ) PARTITION BY RANGE (changed_at)
    """

    # FIX: 12 meses + partición DEFAULT para no perder registros
    months = [
      {"2025-01-01", "2025-02-01", "2025_01"}, {"2025-02-01", "2025-03-01", "2025_02"},
      {"2025-03-01", "2025-04-01", "2025_03"}, {"2025-04-01", "2025-05-01", "2025_04"},
      {"2025-05-01", "2025-06-01", "2025_05"}, {"2025-06-01", "2025-07-01", "2025_06"},
      {"2025-07-01", "2025-08-01", "2025_07"}, {"2025-08-01", "2025-09-01", "2025_08"},
      {"2025-09-01", "2025-10-01", "2025_09"}, {"2025-10-01", "2025-11-01", "2025_10"},
      {"2025-11-01", "2025-12-01", "2025_11"}, {"2025-12-01", "2026-01-01", "2025_12"}
    ]
    for {from, to, name} <- months do
      execute "CREATE TABLE audit_log_#{name} PARTITION OF audit_log
               FOR VALUES FROM ('#{from}') TO ('#{to}')"
    end
    execute "CREATE TABLE audit_log_default PARTITION OF audit_log DEFAULT"
    create index(:audit_log, [:tenant_id, :record_id, :changed_at])

    # ── Reservations con exclusión GIST ──────────────────────────────
    create table(:reservations, primary_key: false) do
      add :id,          :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :tenant_id,   :uuid, null: false
      add :resource_id, :uuid, null: false
      add :period,      :tsrange, null: false
      add :created_by,  :uuid
      timestamps()
    end
    execute """
    ALTER TABLE reservations ADD CONSTRAINT no_overlap
    EXCLUDE USING gist (tenant_id WITH =, resource_id WITH =, period WITH &&)
    """
  end

  def down, do: execute "DROP TABLE IF EXISTS reservations, audit_log, entities, tenants CASCADE"
end
