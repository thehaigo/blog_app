defmodule BlogApp.Api do
  alias Ecto.Changeset

  def client() do
    url = Application.get_env(:blog_app, :server_address, "http://localhost:4000")
    req = Req.new(base_url: url <> "/api/v1")

    case File.read(BlogApp.token_path()) do
      {:ok, token} ->
        Req.Request.put_header(req, "authorization", "Bearer #{token}")

      {:error, _} ->
        req
    end
  end

  def client(:no_auth) do
    url = Application.get_env(:blog_app, :server_address, "http://localhost:4000")
    Req.new(base_url: url <> "/api/v1")
  end

  def assign_error(changeset, resp) do
    changeset
    |> Map.put(:errors, [])
    |> then(
      &Enum.reduce(resp.body["errors"], &1, fn {k, v}, acc ->
        Changeset.add_error(acc, String.to_existing_atom(k), List.first(v))
      end)
    )
    |> Map.put(:action, :update)
  end

  def key_convert(res) do
    Enum.into(res, %{}, fn {k, v} -> {String.to_atom(k), v} end)
  end
end
