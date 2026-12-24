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

  # Job applications, with the HR people / referrers and the interview rounds of each one.
  post 'applications/import', to: 'application_imports#create', as: :application_imports
  resources :applications do
    resource :extraction, only: :create, controller: 'application_extractions'
    resource :status, only: :update, controller: 'application_statuses'
    resource :pasted_description, only: :create, controller: 'application_pasted_descriptions'
    resources :contacts, only: %i[create destroy], controller: 'application_contacts'
    resources :interview_rounds, except: %i[index show]
  end

  # The applications as a Kanban board; `columns` loads more cards of one column.
  resource :kanban, only: :show, controller: 'kanban' do
    resources :columns, only: :show, controller: 'kanban/columns'
  end

  # CSV and PDF files of the filtered list.
  resources :exports, only: %i[create destroy] do
    get :download, on: :member
  end

  # Companies and contacts, private to each user (spec A9).
  resources :companies
  resources :contacts

  # Settings (spec §3.7): one page, one controller per section.
  resource :settings, only: :show
  namespace :settings do
    resource :profile, only: :update
    resource :appearance, only: :update
    resource :ai, only: :update, controller: 'ai'
    resource :api_key, only: :destroy
    resource :account, only: :destroy
  end

  # UI language switcher (en / vi).
  resource :locale, only: :update

  # Preview sent emails in development.
  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  root 'dashboard#show'
end
