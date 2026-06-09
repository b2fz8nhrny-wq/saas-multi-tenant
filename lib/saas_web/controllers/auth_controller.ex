defmodule SaasWeb.AuthController do
  use SaasWeb, :controller
  alias Saas.Auth

  def login(conn, %{"email" => email, "password" => pwd}) do
    case Auth.authenticate_user(email, pwd) do
      {:ok, user, tenant_id} ->
        # Token firmado con atom keys para coherencia interna
        token = Phoenix.Token.sign(conn, "user salt", %{
          user_id:   user.id,
          tenant_id: tenant_id,
          role:      user.role
        })
        json(conn, %{token: token, tenant_id: tenant_id})

      {:error, _} ->
        conn |> put_status(401) |> json(%{error: "unauthorized"})
    end
  end
end
