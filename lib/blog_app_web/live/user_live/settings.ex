defmodule BlogAppWeb.UserLive.Settings do
  use BlogAppWeb, :live_view

  alias BlogApp.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      name={:setting}
      page_title="Settings"
      flash={@flash}
      current_scope={@current_scope}
    >
      <.form for={@email_form} id="email_form" phx-submit="update_email" phx-change="validate_email">
        <.input
          field={@email_form[:email]}
          type="email"
          label="Email"
          autocomplete="username"
          required
        />
        <.button variant="primary" phx-disable-with="Changing...">Change Email</.button>
      </.form>

      <div class="divider" />
      <.link
        phx-click="open"
        class="btn btn-error text-white normal-case text-xl"
      >
        利用停止
      </.link>

      <dialog id="terminate" class="modal" open={@open}>
        <div class="modal-box">
          <h3 class="text-lg font-bold">BlogAppの利用停止</h3>
          <p class="py-4">この操作は取り消せません</p>
          <p>利用停止を行うと、すべてのデータはアクセスできなくなり、元に戻すことはできません。</p>
          <br />

          <form phx-change="change">
            <label class="text-error" for="terminate">利用停止と入力してください</label>
            <.input type="text" name="terminate" value={@terminate} />
          </form>
          <div class="modal-action">
            <button
              class="btn btn-error text-white"
              phx-click="terminate"
              disabled={!(@terminate == "利用停止")}
            >
              利用停止
            </button>
            <form method="dialog">
              <!-- if there is a button in form, it will close the modal -->
              <button phx-click="close" class="btn">キャンセル</button>
            </form>
          </div>
        </div>
        <form method="dialog" class="modal-backdrop">
          <button phx-click="close">close</button>
        </form>
      </dialog>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_scope.user
    email_changeset = Accounts.change_user_email(user, %{}, validate_unique: false)

    socket =
      socket
      |> assign(:current_email, user.email)
      |> assign(:email_form, to_form(email_changeset))
      |> assign(:trigger_submit, false)
      |> assign(:open, false)
      |> assign(:terminate, "")

    {:ok, socket}
  end

  @impl true
  def handle_event("validate_email", params, socket) do
    %{"user" => user_params} = params

    email_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_email(user_params, validate_unique: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form)}
  end

  def handle_event("update_email", params, socket) do
    %{"user" => user_params} = params
    user = socket.assigns.current_scope.user

    case Accounts.change_user_email(user, user_params) do
      %{valid?: true} = _changeset ->
        info = "A link to confirm your email change has been sent to the new address."
        {:noreply, socket |> put_flash(:info, info)}

      changeset ->
        {:noreply, assign(socket, :email_form, to_form(changeset, action: :insert))}
    end
  end

  def handle_event("open", _, socket), do: {:noreply, assign(socket, :open, true)}

  def handle_event("close", _, socket) do
    socket
    |> assign(:open, false)
    |> assign(:terminate, "")
    |> then(&{:noreply, &1})
  end

  def handle_event("change", params, socket) do
    socket
    |> assign(:terminate, params["terminate"])
    |> then(&{:noreply, &1})
  end

  def handle_event("terminate", _params, socket) do
    case Accounts.terminate() do
      :ok ->
        socket
        |> put_flash(:info, "BlogAppを利用停止しました")
        |> redirect(to: ~p"/")
        |> then(&{:noreply, &1})

      _ ->
        socket
        |> put_flash(:error, "利用停止に失敗しました")
        |> assign(:open, false)
        |> assign(:terminate, "")
        |> then(&{:noreply, &1})
    end
  end
end
