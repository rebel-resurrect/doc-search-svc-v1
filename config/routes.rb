Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # API routes
  namespace :api do
    namespace :v1 do
      get "hello", to: "hello#index"

      # Document search endpoints
      get "search", to: "search#index"

      # Document CRUD endpoints
      resources :documents, only: [:create, :show, :destroy]

      # Bulk operations (test/development only)
      resource :bulk_documents, only: [:create, :destroy]
    end
  end

  # Defines the root path route ("/")
  # root "posts#index"
end
