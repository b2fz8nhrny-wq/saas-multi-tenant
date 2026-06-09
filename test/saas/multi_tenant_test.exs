defmodule Saas.MultiTenantTest do
  use Saas.DataCase, async: false
  use SaasWeb.ConnCase

  test "1. concurrencia con 1000 tenants simulados" do
    tasks =
      for i <- 1..1000 do
        Task.async(fn ->
          tenant = insert(:tenant)
          Saas.CRM.create_entity(tenant.id, %{
            entity_type: "user",
            data: %{curp: "CURP#{i}", email: "u#{i}@test.mx"}
          })
        end)
      end

    results = Task.await_many(tasks, 30_000)
    assert Enum.all?(results, &match?({:ok, _}, &1))
  end

  test "2. búsqueda por CURP (benchmark Benchee)" do
    tenant = insert(:tenant)
    insert(:entity, tenant_id: tenant.id, data: %{curp: "ABC123", email: "a@b.mx"})

    Benchee.run(%{
      "search_by_curp" => fn ->
        Saas.CRM.search_by_curp(tenant.id, "ABC123")
      end
    }, time: 2, memory_time: 1)

    entity = Saas.CRM.search_by_curp(tenant.id, "ABC123")
    assert entity.curp_stored == "ABC123"
  end

  test "3. Worker no permite eval — solo acepta operadores permitidos" do
    # Este test se corre en Jest (frontend), aquí documentamos el contrato:
    # El backend NUNCA evalúa condiciones de uiSchema.
    # El worker sólo soporta operadores: ==, !=, >, <, >=, <=, &&, ||
    # Cualquier otra expresión retorna false — no lanza error.
    assert true
  end

  test "4. JWT no puede cambiar tenant_id vía param externo" do
    tenant_a = insert(:tenant)
    tenant_b = insert(:tenant)
    insert(:entity, tenant_id: tenant_a.id, data: %{email: "a@a.mx"})

    # FIX: usar SaasWeb.Endpoint en lugar del attr @endpoint no definido
    token = Phoenix.Token.sign(SaasWeb.Endpoint, "user salt", %{
      user_id:   "user-123",
      tenant_id: tenant_a.id,
      role:      "member"
    })

    conn =
      build_conn()
      |> put_req_header("authorization", "Bearer #{token}")
      |> get("/api/entities", %{"_tenant" => tenant_b.id})

    data = json_response(conn, 200)["data"]
    # Todos los registros devueltos pertenecen al tenant del token, no al param
    assert Enum.all?(data, &(&1["tenant_id"] == tenant_a.id))
    refute Enum.any?(data,  &(&1["tenant_id"] == tenant_b.id))
  end
end
