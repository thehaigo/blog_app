defmodule BlogAppWeb.UserLive.Welcome do
  use BlogAppWeb, :live_view

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="hero bg-base-200 h-[80vh]">
        <div class="hero-content text-center">
          <div class="max-w-md">
            <h1 class="text-4xl font-bold">Welcome A New Blog</h1>
            <p class="py-6">
              your ID is {@current_scope.user.id}
            </p>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
