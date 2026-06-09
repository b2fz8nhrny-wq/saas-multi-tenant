defmodule SaasWeb.ChatChannel do
  use Phoenix.Channel

  def join("chat:" <> tenant_id, _payload, socket) do
    # Validar que el socket pertenece al tenant correcto
    if socket.assigns.tenant_id == tenant_id do
      {:ok, assign(socket, :room, tenant_id)}
    else
      {:error, %{reason: "unauthorized"}}
    end
  end

  def handle_in("new_message", %{"body" => body, "entity_id" => _entity_id}, socket) do
    broadcast!(socket, "new_message", %{
      body: body,
      user: socket.assigns.current_user,
      at:   DateTime.utc_now() |> DateTime.to_iso8601()
    })
    {:noreply, socket}
  end
end
