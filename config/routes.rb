require_relative "redirect_map"

Rails.application.routes.draw do
  def dynamic_constraint
    /[^\/]+/
  end

  concern :range_searchable, BlacklightRangeLimit::Routes::RangeSearchable.new
  mount Blacklight::Engine => "/"
  mount Arclight::Engine => "/"

  root to: "catalog#index"
  concern :searchable, Blacklight::Routes::Searchable.new

  # Define permissive track/raw routes first because Blacklight's default :id
  # constraint rejects the periods in our finding-aid IDs.
  constraints(id: dynamic_constraint) do
    post "/catalog/:id/track", to: "catalog#track"
    get "/catalog/:id/raw", to: "catalog#raw", defaults: { format: "json" }
  end

  resource :catalog, only: [], as: "catalog", path: "/catalog", controller: "catalog" do
    concerns :searchable
    concerns :range_searchable
  end
  devise_for :users

  concern :exportable, Blacklight::Routes::Exportable.new
  concern :hierarchy, Arclight::Routes::Hierarchy.new

  constraints(id: dynamic_constraint) do
    get "/catalog/:id", to: "catalog#permanent_id_redirect", constraints: lambda { |request|
      FindingAid::RedirectResolver.new(redirect_map: REDIRECT_MAP)
        .redirect?(request.path_parameters[:id])
    }
  end

  resources :solr_documents, only: [ :show ], path: "/catalog", controller: "catalog",
                             constraints: { id: dynamic_constraint } do
    concerns :hierarchy
    concerns :exportable
  end

  resources :bookmarks, only: [ :index, :update, :create, :destroy ] do
    concerns :exportable

    collection do
      delete "clear"
    end
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  resources :repositories, only: %i[index show], controller: "arclight/repositories" do
    member do
      get :about
    end
  end

  def collection_slug_constraint
    /[a-zA-Z0-9.-]+/
  end

  get "/catalog/:id/xml", action: "ead_download", controller: "catalog", as: "ead_download",
      constraints: { id: collection_slug_constraint }

  get "/catalog/:id/html", action: "html_download", controller: "catalog", as: "html_download",
      constraints: { id: collection_slug_constraint }

  get "/catalog/:id/pdf", action: "pdf_download", controller: "catalog", as: "pdf_download",
      constraints: { id: collection_slug_constraint }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Error pages (see config.exceptions_app in config/application.rb)
  match "/404", to: "errors#not_found", via: :all

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
