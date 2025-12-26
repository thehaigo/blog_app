defmodule BlogAppWeb.PostLive.Form do
  use BlogAppWeb, :live_view

  alias BlogApp.Posts
  alias BlogApp.Posts.Post

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app page_title={@page_title} flash={@flash} current_scope={@current_scope}>
      <:back>
        <.link navigate={return_path(@current_scope, @return_to, @post)}>Back</.link>
      </:back>

      <.form for={@form} class id="post-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:text]} type="text" label="Text" />
        <div class="p-4">
          <div class="text-sm text-gray-600 text-center">
            <label
              for={@uploads.images.ref}
              class="bg-white text-primary"
            >
              <.icon name="hero-photo" class="w-[20vw] h-[10vh] text-primary" />
              <.live_file_input upload={@uploads.images} class="hidden" />
              <span>画像をアップロード</span>
            </label>
          </div>
        </div>

        <section phx-drop-target={@uploads.images.ref}>
          <%!-- render each avatar entry --%>
          <article :for={entry <- @uploads.images.entries} class="upload-entry flex">
            <div class="relative w-1/2">
              <figure class="">
                <.live_img_preview entry={entry} />
                <figcaption>{entry.client_name}</figcaption>
              </figure>

              <button
                class="absolute -top-2 -right-2 bg-white border-1 rounded-full"
                type="button"
                phx-click="cancel-upload"
                phx-value-ref={entry.ref}
                aria-label="cancel"
              >
                <.icon name="hero-x-mark" class="w-6 h-6" />
              </button>

              <%!-- Phoenix.Component.upload_errors/2 returns a list of error atoms --%>
              <p :for={err <- upload_errors(@uploads.images, entry)} class="alert alert-danger">
                {error_to_string(err)}
              </p>

              <%!-- Phoenix.Component.upload_errors/1 returns a list of error atoms --%>
              <p :for={err <- upload_errors(@uploads.images)} class="alert alert-danger">
                {error_to_string(err)}
              </p>
            </div>
          </article>
        </section>
        <footer>
          <.button phx-disable-with="Saving..." variant="primary">Save Post</.button>
          <.button navigate={return_path(@current_scope, @return_to, @post)}>Cancel</.button>
        </footer>
      </.form>
    </Layouts.app>
    """
  end

  @impl true
  def mount(params, _session, socket) do
    {:ok,
     socket
     |> assign(:uploaded_files, [])
     |> allow_upload(:images, accept: ~w(.jpg .jpeg .png), max_entries: 2)
     |> assign(:return_to, return_to(params["return_to"]))
     |> apply_action(socket.assigns.live_action, params)}
  end

  defp return_to("show"), do: "show"
  defp return_to(_), do: "index"

  defp apply_action(socket, :edit, %{"id" => id}) do
    post = Posts.get_post!(socket.assigns.current_scope, id)

    socket
    |> assign(:page_title, "Edit Post")
    |> assign(:post, post)
    |> assign(:form, to_form(Posts.change_post(socket.assigns.current_scope, post)))
  end

  defp apply_action(socket, :new, _params) do
    post = %Post{user_id: socket.assigns.current_scope.user.id}

    socket
    |> assign(:page_title, "New Post")
    |> assign(:post, post)
    |> assign(:form, to_form(Posts.change_post(socket.assigns.current_scope, post)))
  end

  @impl true
  def handle_event("validate", %{"post" => post_params}, socket) do
    changeset = Posts.change_post(socket.assigns.current_scope, socket.assigns.post, post_params)
    {:noreply, assign(socket, form: to_form(changeset, action: :validate))}
  end

  def handle_event("save", %{"post" => post_params}, socket) do
    save_post(socket, socket.assigns.live_action, post_params)
  end

  def handle_event("cancel-upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :images, ref)}
  end

  defp save_post(socket, :edit, post_params) do
    case Posts.update_post(socket.assigns.current_scope, socket.assigns.post, post_params) do
      {:ok, post} ->
        {:noreply,
         socket
         |> put_flash(:info, "Post updated successfully")
         |> handle_uploaded_entries(post)
         |> push_navigate(
           to: return_path(socket.assigns.current_scope, socket.assigns.return_to, post)
         )}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp save_post(socket, :new, post_params) do
    case Posts.create_post(socket.assigns.current_scope, post_params) do
      {:ok, post} ->
        {:noreply,
         socket
         |> put_flash(:info, "Post created successfully")
         |> handle_uploaded_entries(post)
         |> push_navigate(
           to: return_path(socket.assigns.current_scope, socket.assigns.return_to, post)
         )}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp handle_uploaded_entries(socket, post) do
    case uploaded_entries(socket, :images) do
      {[_ | _] = entries, []} ->
        for entry <- entries do
          consume_uploaded_entry(socket, entry, fn %{path: path} ->
            Posts.upload(post.id, path, entry.client_name, entry.client_type)
          end)
        end

        socket

      _ ->
        socket
    end
  end

  defp return_path(_scope, "index", _post), do: ~p"/posts"
  defp return_path(_scope, "show", post), do: ~p"/posts/#{post}"

  defp error_to_string(:too_large), do: "Too large"
  defp error_to_string(:not_accepted), do: "You have selected an unacceptable file type"
  defp error_to_string(:too_many_files), do: "You have selected too many files"
end
