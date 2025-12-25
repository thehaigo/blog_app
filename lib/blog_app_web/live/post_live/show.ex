defmodule BlogAppWeb.PostLive.Show do
  use BlogAppWeb, :live_view

  alias BlogApp.Posts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <:back>
        <.link navigate={~p"/posts"}>Back</.link>
      </:back>
      <:actions>
        <.button navigate={~p"/posts/#{@post}/edit?return_to=show"}>
          <.icon name="hero-pencil-square" /> Edit
        </.button>
      </:actions>

      <.header>
        Post {@post.id}
        <:subtitle>This is a post record from your database.</:subtitle>
      </.header>

      <.list>
        <:item title="Text">{@post.text}</:item>
      </.list>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    if connected?(socket) do
      Posts.subscribe_posts(socket.assigns.current_scope)
    end

    {:ok,
     socket
     |> assign(:page_title, "Show Post")
     |> assign(:post, Posts.get_post!(socket.assigns.current_scope, id))}
  end

  @impl true
  def handle_info(
        {:updated, %BlogApp.Posts.Post{id: id} = post},
        %{assigns: %{post: %{id: id}}} = socket
      ) do
    {:noreply, assign(socket, :post, post)}
  end

  def handle_info(
        {:deleted, %BlogApp.Posts.Post{id: id}},
        %{assigns: %{post: %{id: id}}} = socket
      ) do
    {:noreply,
     socket
     |> put_flash(:error, "The current post was deleted.")
     |> push_navigate(to: ~p"/posts")}
  end

  def handle_info({type, %BlogApp.Posts.Post{}}, socket)
      when type in [:created, :updated, :deleted] do
    {:noreply, socket}
  end
end
