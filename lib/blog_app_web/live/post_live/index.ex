defmodule BlogAppWeb.PostLive.Index do
  use BlogAppWeb, :live_view

  alias BlogApp.Posts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Listing Posts
        <:actions>
          <.button variant="primary" navigate={~p"/posts/new"}>
            <.icon name="hero-plus" /> New Post
          </.button>
        </:actions>
      </.header>

      <.table
        id="posts"
        rows={@streams.posts}
        row_click={fn {_id, post} -> JS.navigate(~p"/posts/#{post}") end}
      >
        <:col :let={{_id, post}} label="Text">
          {post.text}
          <%= for image <- post.images do %>
            <img src={"http://localhost:4000/images/uploads/#{image}"} />
          <% end %>
        </:col>
        <:action :let={{_id, post}}>
          <div class="sr-only">
            <.link navigate={~p"/posts/#{post}"}>Show</.link>
          </div>
          <.link navigate={~p"/posts/#{post}/edit"}>Edit</.link>
        </:action>
        <:action :let={{_id, post}}>
          <button onclick={"modal_#{post.id}.showModal()"}>Delete</button>
          <dialog id={"modal_#{post.id}"} class="modal">
            <div class="modal-box">
              <h3 class="text-lg font-bold">Are you sure?</h3>
              <div class="modal-action">
                <form method="dialog">
                  <.button
                    onclick={"modal_#{post.id}.close()"}
                    phx-click={JS.push("delete", value: %{id: post.id})}
                  >
                    Delete
                  </.button>
                  <button class="btn">Cancel</button>
                </form>
              </div>
            </div>
            <form method="dialog" class="modal-backdrop">
              <button>close</button>
            </form>
          </dialog>
        </:action>
      </.table>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Posts.subscribe_posts(socket.assigns.current_scope)
    end

    {:ok,
     socket
     |> assign(:page_title, "Listing Posts")
     |> stream(:posts, list_posts(socket.assigns.current_scope))}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    post = Posts.get_post!(socket.assigns.current_scope, id)
    {:ok, _} = Posts.delete_post(socket.assigns.current_scope, post)

    {:noreply, stream_delete(socket, :posts, post)}
  end

  @impl true
  def handle_info({type, %BlogApp.Posts.Post{}}, socket)
      when type in [:created, :updated, :deleted] do
    {:noreply, stream(socket, :posts, list_posts(socket.assigns.current_scope), reset: true)}
  end

  defp list_posts(current_scope) do
    Posts.list_posts(current_scope)
  end
end
