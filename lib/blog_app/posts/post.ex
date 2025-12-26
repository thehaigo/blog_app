defmodule BlogApp.Posts.Post do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, Ecto.ULID, autogenerate: true}
  @foreign_key_type Ecto.ULID

  schema "posts" do
    field :text, :string
    field :images, {:array, :string}
    belongs_to :user, BlogApp.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(post, attrs, user_scope) do
    post
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> put_change(:user_id, user_scope.user.id)
  end
end
