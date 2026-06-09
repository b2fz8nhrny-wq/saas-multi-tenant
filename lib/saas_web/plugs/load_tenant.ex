defmodule SaasWeb.Plugs.LoadTenant do
  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, claims}         <- Phoenix.Token.verify(
                                    conn, "user salt", token, max_age: 86_400) do
      # FIX: Phoenix.Token devuelve atom keys (no string keys).
      # claims.tenant_id — NO claims["tenant_id"]
      conn
      |> assign(:current_tenant, claims.tenant_id)
      |> assign(:current_user_id, claims.user_id)
      |> assign(:current_role,    claims.role)
    else
      _ ->
        conn
        |> put_status(401)
        |> Phoenix.Controller.json(%{error: "invalid or expired token" })
        |> halt()
    end
  end
end
