defmodule Saas.Auth do
  alias Saas.Repo
  alias Saas.Auth.User
  import Ecto.Query

  def authenticate_user(email, password) do
    user =
      from(u in User,
        where: u.email == ^email and is_nil(u.deleted_at),
        preload: [:tenant]
      )
      |> Repo.one()

    with %User{} <- user,
         true <- Bcrypt.verify_pass(password, user.password_hash) do
      {:ok, user, user.tenant_id}
    else
      _ ->
        # Timing attack prevention
        Bcrypt.no_user_verify()
        {:error, :unauthorized}
    end
  end
end
