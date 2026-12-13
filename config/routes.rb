Rails.application.routes.draw do
  # Health check for load balancers and uptime monitors.
  get 'up' => 'rails/health#show', as: :rails_health_check

  # Authentication (email + password).
  resource :registration, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]

  # UI language switcher (en / vi).
  resource :locale, only: :update

  # Preview sent emails in development.
  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  root 'dashboard#show'
end
