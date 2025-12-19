defmodule BlogApp do
  use Application
  @env Mix.env()
  def config_dir() do
    case(@env) do
      :test ->
        "tmp"

      _ ->
        {path, _} =
          Code.eval_string("Path.join([Desktop.OS.home(), dir, app])",
            dir: ".config",
            app: "blog_app"
          )

        path
    end
  end

  def token_path() do
    config_dir() <> "/token"
  end

  @app Mix.Project.config()[:app]
  def start(:normal, []) do
    File.mkdir_p!(config_dir())

    :session = :ets.new(:session, [:named_table, :public, read_concurrency: true])

    children = [
      BlogApp.Repo,
      {Phoenix.PubSub, name: BlogApp.PubSub},
      {Finch, name: BlogApp.Finch},
      BlogAppWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: BlogApp.Supervisor]
    {:ok, sup} = Supervisor.start_link(children, opts)

    {:ok, {_ip, port}} = Bandit.PhoenixAdapter.server_info(BlogAppWeb.Endpoint, :http)

    {:ok, _} =
      Supervisor.start_child(sup, {
        Desktop.Window,
        [
          app: @app,
          id: BlogAppWindow,
          title: "blog_app",
          size: {400, 800},
          url: "http://localhost:#{port}"
        ]
      })
  end

  def config_change(changed, _new, removed) do
    BlogAppWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
