Rails.application.routes.draw do
  # Health check for load balancers and uptime monitors.
  get 'up' => 'rails/health#show', as: :rails_health_check

  # UI language switcher (en / vi).
  resource :locale, only: :update

  root 'dashboard#show'
end
