defmodule BlogAppWeb.UserLive.Registration do
  use BlogAppWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app use_bottom={false} flash={@flash} current_scope={@current_scope}>
      <div class="hero bg-base-200 h-[80vh]">
        <div class="hero-content text-center">
          <div class="max-w-md">
            <h1 class="text-4xl font-bold">A New Way to Blog</h1>
            <p class="py-6">
              Simple. Powerful. Built for today’s web.
            </p>
            <.link href={~p"/users/guest"} method="post" class="btn btn-xl btn-primary">
              Get Started
            </.link>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, %{assigns: %{current_scope: %{user: user}}} = socket)
      when not is_nil(user) do
    {:ok, redirect(socket, to: BlogAppWeb.UserAuth.signed_in_path(socket))}
  end

  def mount(_params, _session, socket) do
    {:ok, socket}
  end
end
