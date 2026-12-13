Rails.application.routes.draw do
  # Health check for load balancers and uptime monitors.
  get 'up' => 'rails/health#show', as: :rails_health_check

  # Authentication: email + password, and Google (POST /auth/google_oauth2 is handled by OmniAuth).
  resource :registration, only: %i[new create]
  resource :session, only: %i[new create destroy]
  get 'auth/:provider/callback', to: 'omniauth_callbacks#create', as: :omniauth_callback,
                                 constraints: { provider: 'google_oauth2' }
  get 'auth/failure', to: 'omniauth_callbacks#failure', as: :omniauth_failure
  resources :passwords, param: :token, only: %i[new create edit update]

  # UI language switcher (en / vi).
  resource :locale, only: :update

  # Preview sent emails in development.
  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  root 'dashboard#show'
end
