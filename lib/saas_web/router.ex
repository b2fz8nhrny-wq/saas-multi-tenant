defmodule SaasWeb.Router do
  use SaasWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :authenticated do
    plug SaasWeb.Plugs.LoadTenant
  end

  # Rutas públicas
  scope "/api", SaasWeb do
    pipe_through :api
    post "/auth/login", AuthController, :login
  end

  # Rutas protegidas
  scope "/api", SaasWeb do
    pipe_through [:api, :authenticated]
    get  "/entities",       EntityController,  :index
    post "/entities",       EntityController,  :create
    get  "/widget/script",  WidgetController,  :script
  end
end
