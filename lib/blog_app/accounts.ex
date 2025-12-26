defmodule BlogApp.Accounts do
  @moduledoc """
  The Accounts context.
  """
  alias BlogApp.Api
  alias BlogApp.Accounts.User

  def register_user(attrs) do
    {:ok, resp} =
      Api.client(:no_auth)
      |> Req.post(url: "/users/register", json: %{user: attrs})

    case resp.status do
      200 ->
        File.write!(BlogApp.token_path(), resp.body["token"])
        {:ok, %User{id: attrs.id}}

      422 ->
        %User{}
        |> User.guest_changeset(attrs)
        |> Api.assign_error(resp)
        |> then(&{:error, &1})

      _ ->
        {:error, User.guest_changeset(%User{}, attrs)}
    end
  end

  @doc """
  Checks whether the user is in sudo mode.

  The user is in sudo mode when the last authentication was done no further
  than 20 minutes ago. The limit can be given as second argument in minutes.
  """
  def sudo_mode?(user, minutes \\ -20)

  def sudo_mode?(%User{authenticated_at: ts}, minutes) when is_struct(ts, DateTime) do
    DateTime.after?(ts, DateTime.utc_now() |> DateTime.add(minutes, :minute))
  end

  def sudo_mode?(_user, _minutes), do: false

  @doc """
  Returns an `%Ecto.Changeset{}` for changing the user email.

  See `BlogApp.Accounts.User.email_changeset/3` for a list of supported options.

  ## Examples

      iex> change_user_email(user)
      %Ecto.Changeset{data: %User{}}

  """
  def change_user_email(user, attrs \\ %{}, opts \\ []) do
    User.email_changeset(user, attrs, opts)
  end

  @doc """
  Updates the user email using the given token.

  If the token matches, the user email is updated and the token is deleted.
  """
  def update_user_email(user, token) do
  end

  ## Session

  @doc """
  Generates a session token.
  """
  def generate_user_session_token(_) do
    {:ok, resp} =
      Req.post(Api.client(), url: "/refresh_token")

    case resp.status do
      200 ->
        File.write!(BlogApp.token_path(), resp.body["token"])

        resp.body["token"]

      _ ->
        nil
    end
  end

  @doc """
  Gets the user with the given signed token.

  If the token is valid `{user, token_inserted_at}` is returned, otherwise `nil` is returned.
  """
  def get_user_by_session_token(_) do
    {:ok, resp} = Req.get(Api.client(), url: "/users/status")

    case resp.status do
      200 ->
        {:ok, datetime, _} = DateTime.from_iso8601(resp.body["token_inserted_at"])

        {%User{id: resp.body["id"], email: resp.body["email"]}, datetime}

      401 ->
        nil

      400 ->
        raise Ecto.NoResultsError

      _ ->
        nil
    end
  end

  @doc """
  Deletes the signed token with the given context.
  """
  def delete_user_session_token(token) do
    {:ok, resp} = Req.post(Api.client(), url: "/logout", json: %{token: token})

    case resp.status do
      200 ->
        File.rm(BlogApp.token_path())
        :ok

      _ ->
        :error
    end
  end

  def terminate() do
    {:ok, resp} = Req.post(Api.client(), url: "/terminate")

    case resp.status do
      200 ->
        File.rm(BlogApp.config_dir() <> "/token")
        :ok

      _ ->
        nil
    end
  end
end
