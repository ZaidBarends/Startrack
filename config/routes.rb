Rails.application.routes.draw do
  root "home#index"

  get "sign-up", to: "registrations#new", as: :sign_up
  post "sign-up", to: "registrations#create"
  get "sign-in", to: "sessions#new", as: :sign_in
  post "sign-in", to: "sessions#create"
  delete "sign-out", to: "sessions#destroy", as: :sign_out

  namespace :web_admin, path: "web-admin" do
    root "dashboard#index"
    resource :session, only: [:new, :create, :destroy]
    resource :account_switch, only: [:update]
    resources :memberships, only: [:index, :update]
    resources :invites, only: [:index, :create] do
      member do
        patch :resend
        delete :revoke
      end
    end
    resource :account_controls, only: [:show, :update], controller: :account_controls
    resources :audit_events, only: [:index]
    resource :diagnostics, only: [:show]
  end

  get "dashboard", to: "dashboard#index", as: :dashboard
  get "dashboard/export_financials", to: "dashboard#export_financials", as: :export_financials_dashboard
  resource :dashboard_preferences, only: [:edit, :update] do
    collection do
      patch :reset
    end
  end

  resources :clients do
    resources :tasks do
      collection do
        get :templates
        post :bulk_apply_templates
      end
    end
  end
  resource :calendar, only: [:show], controller: :calendar
  resources :calendar_events, only: [:index, :create, :update, :destroy]
  resource :google_calendar_connection, only: [:show, :create, :destroy] do
    collection do
      get :callback
      post :import_events
    end
  end
  resources :projects
  resources :invoices do
    collection do
      get :export
    end

    member do
      patch :mark_paid
      patch :mark_unpaid
      patch :send_invoice
      get :download_pdf
      post :start_checkout
    end
  end
  resources :recurring_invoice_schedules, path: "recurring-invoices" do
    member do
      post :run_now
      patch :pause
      patch :resume
    end
  end
  resources :public_invoices, path: "invoices/public", param: :public_token, only: [:show] do
    member do
      post :request_otp
      patch :verify_otp
    end
  end
  resources :contracts
  resources :public_contracts, path: "contracts/public", param: :share_token, only: [:show] do
    member do
      post :request_otp
      patch :verify_otp
      patch :sign
    end
  end
  resources :expenses do
    collection do
      get :export
    end
  end
  resource :billing, only: [:show], controller: :billing
  post "webhooks/payfast", to: "payfast_webhooks#create", as: :payfast_webhooks

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
