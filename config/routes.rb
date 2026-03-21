Rails.application.routes.draw do
  root "audits#index"

  resources :audits, only: [ :index, :create, :show ]

  get "up" => "rails/health#show", as: :rails_health_check
end
