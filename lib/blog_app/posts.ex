defmodule BlogApp.Posts do
  @moduledoc """
  The Posts context.
  """
  alias BlogApp.Posts.Post
  alias BlogApp.Accounts.Scope
  alias BlogApp.Api

  @doc """
  Subscribes to scoped notifications about any post changes.

  The broadcasted messages match the pattern:

    * {:created, %Post{}}
    * {:updated, %Post{}}
    * {:deleted, %Post{}}

  """
  def subscribe_posts(%Scope{} = scope) do
    key = scope.user.id

    Phoenix.PubSub.subscribe(BlogApp.PubSub, "user:#{key}:posts")
  end

  defp broadcast_post(%Scope{} = scope, message) do
    key = scope.user.id

    Phoenix.PubSub.broadcast(BlogApp.PubSub, "user:#{key}:posts", message)
  end

  @doc """
  Returns the list of posts.

  ## Examples

      iex> list_posts(scope)
      [%Post{}, ...]

  """
  def list_posts(%Scope{} = scope) do
    {:ok, resp} = Req.get(Api.client(), url: "/posts")

    case resp.status do
      200 ->
        Enum.map(resp.body["data"], &convert_post(&1, scope))

      _ ->
        []
    end
  end

  @doc """
  Gets a single post.

  Raises `Ecto.NoResultsError` if the Post does not exist.

  ## Examples

      iex> get_post!(scope, 123)
      %Post{}

      iex> get_post!(scope, 456)
      ** (Ecto.NoResultsError)

  """
  def get_post!(%Scope{} = scope, id) do
    {:ok, resp} = Req.get(Api.client(), url: "/posts/#{id}")

    case resp.status do
      200 ->
        convert_post(resp.body["data"], scope)

      _ ->
        raise Ecto.NoResultsError
    end
  end

  @doc """
  Creates a post.

  ## Examples

      iex> create_post(scope, %{field: value})
      {:ok, %Post{}}

      iex> create_post(scope, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_post(%Scope{} = scope, attrs) do
    {:ok, resp} = Req.post(Api.client(), url: "/posts", json: %{post: attrs})

    case resp.status do
      201 ->
        post = convert_post(resp.body["data"], scope)
        broadcast_post(scope, {:created, post})
        {:ok, post}

      422 ->
        %Post{}
        |> Post.changeset(attrs, scope)
        |> Api.assign_error(resp)
        |> then(&{:error, &1})

      _ ->
        {:error, Post.changeset(%Post{}, attrs, scope)}
    end
  end

  @doc """
  Updates a post.

  ## Examples

      iex> update_post(scope, post, %{field: new_value})
      {:ok, %Post{}}

      iex> update_post(scope, post, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_post(%Scope{} = scope, %Post{} = post, attrs) do
    true = post.user_id == scope.user.id

    {:ok, resp} =
      Req.patch(Api.client(),
        url: "/posts/#{post.id}",
        json: %{post: Map.put(attrs, "id", post.id)}
      )

    case resp.status do
      200 ->
        post = convert_post(resp.body["data"], scope)
        broadcast_post(scope, {:updated, post})
        {:ok, post}

      422 ->
        %Post{}
        |> Post.changeset(attrs, scope)
        |> Api.assign_error(resp)
        |> then(&{:error, &1})

      _ ->
        {:error, Post.changeset(%Post{}, attrs, scope)}
    end
  end

  @doc """
  Deletes a post.

  ## Examples

      iex> delete_post(scope, post)
      {:ok, %Post{}}

      iex> delete_post(scope, post)
      {:error, %Ecto.Changeset{}}

  """
  def delete_post(%Scope{} = scope, %Post{} = post) do
    true = post.user_id == scope.user.id

    {:ok, resp} =
      Req.delete(Api.client(), url: "/posts/#{post.id}")

    case resp.status do
      204 ->
        broadcast_post(scope, {:deleted, post})
        {:ok, post}

      _ ->
        {:error, :not_found}
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking post changes.

  ## Examples

      iex> change_post(scope, post)
      %Ecto.Changeset{data: %Post{}}

  """
  def change_post(%Scope{} = scope, %Post{} = post, attrs \\ %{}) do
    true = post.user_id == scope.user.id

    Post.changeset(post, attrs, scope)
  end

  def convert_post(params, scope) do
    Post.changeset(%Post{id: params["id"]}, params, scope)
    |> Ecto.Changeset.apply_changes()
    |> Map.put(:images, params["images"])
  end

  def upload(post_id, path, filename, content_type) do
    options =
      [
        url: "/upload/#{post_id}",
        form_multipart: [file: {File.read!(path), filename: filename, content_type: content_type}]
      ]

    {:ok, resp} = Req.post(Api.client(), options)

    case resp.status do
      200 ->
        {:ok, :created}

      _ ->
        {:error, :fail}
    end
  end
end
