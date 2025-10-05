Rails.application.routes.draw do
  root "dashboard#index"

  # Dashboard
  get "dashboard", to: "dashboard#index"

  # Companies with nested Jobs
  resources :companies do
    resources :jobs, only: [:new, :create], shallow: true
  end

  # Jobs with nested Applications
  resources :jobs do
    resources :applications, only: [:new, :create], shallow: true
    collection do
      get :search
    end
  end

  # Applications with nested Interview Rounds
  resources :applications do
    resources :interview_rounds, only: [:new, :create], shallow: true
    member do
      patch :update_status
    end
  end

  # Interview Rounds
  resources :interview_rounds, only: [:edit, :update, :destroy]

  # PDF Export
  get "applications/:id/export_pdf", to: "applications#export_pdf", as: :export_application_pdf

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA files
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
