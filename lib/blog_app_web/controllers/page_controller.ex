defmodule BlogAppWeb.PageController do
  use BlogAppWeb, :controller

  alias BlogApp.Accounts

  def home(conn, _) do
    redirect_to(conn, conn.assigns.current_scope)
  end

  def redirect_to(conn, %Accounts.Scope{}) do
    redirect(conn, to: ~p"/welcome")
  end

  def redirect_to(conn, nil) do
    redirect(conn, to: ~p"/users/register")
  end
end
