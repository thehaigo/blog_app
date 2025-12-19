defmodule BlogAppWeb.UserSessionController do
  use BlogAppWeb, :controller

  alias BlogApp.Accounts
  alias BlogAppWeb.UserAuth

  def guest(conn, %{}) do
    case Accounts.register_user(%{id: Ecto.ULID.generate(), email: "guest"}) do
      {:ok, user} ->
        conn
        |> put_session(:user_return_to, ~p"/users/settings")
        |> UserAuth.log_in_user(user)

      {:error, _} ->
        conn
        |> put_flash(:error, "サーバーに接続できません")
        |> redirect(to: ~p"/users/register")
    end
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, "Logged out successfully.")
    |> UserAuth.log_out_user()
  end
end
