Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get "ready" => lambda { |_env|
    ActiveRecord::Base.connection.execute("SELECT 1")
    [200, { "Content-Type" => "application/json" }, ['{"service":"triagem","database":"ok"}']]
  }

  # Consulta de apoio/demonstração: resultado da triagem e estado da SAGA.
  namespace :api do
    namespace :v1 do
      resources :triagens, only: :show, param: :consulta_id
    end
  end
end
