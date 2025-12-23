defmodule BlogApp.PostsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `BlogApp.Posts` context.
  """

  @doc """
  Generate a post.
  """
  def post_fixture(scope, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        text: "some text"
      })

    {:ok, post} = BlogApp.Posts.create_post(scope, attrs)
    post
  end
end
