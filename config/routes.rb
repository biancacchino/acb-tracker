Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", :as => :rails_health_check

  resource :import, only: %i[new create]
  resources :holdings, only: :index
  resources :gains, only: :index
  post "graphql", to: "graphql#execute"

  root "holdings#index"
end
