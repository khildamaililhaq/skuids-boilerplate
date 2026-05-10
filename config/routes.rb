Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  # Unified login/logout
  get    "login",  to: "sessions#new",     as: :login
  post   "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  # Dashboard roots
  get "core/dashboard",   to: "core/dashboard#index",   as: :core_dashboard
  get "tenant/dashboard", to: "tenant/dashboard#index", as: :tenant_dashboard

  devise_for :tenant_users
  devise_for :core_users
  devise_for :users

  require "sidekiq/web"

  # Health checks
  get "up"     => "rails/health#show", as: :rails_health_check
  get "health" => "health#show",       as: :health_check

  mount Sidekiq::Web => "/sidekiq"
  mount ActionCable.server => "/cable"

  root "home#index"

  # ─────────────────────────────────────────────────────────
  # Core namespace — HQ super-admin
  # ─────────────────────────────────────────────────────────
  namespace :core do
    # Notifications
    resources :notifications, only: %i[index show] do
      member     { patch :mark_as_read }
      collection { patch :mark_all_as_read }
    end

    # Settings (profile, password, audit log)
    resource :settings, only: [] do
      get   :profile
      get   :password
      get   :log
      patch :update_profile
      patch :update_password
    end

    # Menu permissions
    resource :menu_permissions, only: %i[show update] do
      get :show, action: :index, as: ""
    end

    # Top-level areas (all areas across all tenants)
    resources :areas do
      collection { get :autocomplete }
    end

    # Tenant management
    resources :tenants do
      collection { get :autocomplete }

      # Nested areas under a specific tenant
      resources :areas, module: :tenants do
        collection { get :autocomplete }
      end

      # Tenant user management
      resources :users, module: :tenants

      # Sales team management (API user types)
      resources :sales_acquisitions, module: :tenants do
        collection { get :autocomplete }
      end
      resources :sales_maintains, module: :tenants do
        collection do
          get :autocomplete
          get :areas_autocomplete
        end
      end
      resources :sales_deliveries, module: :tenants do
        collection { get :autocomplete }
      end
      resources :sales_generals, module: :tenants do
        collection { get :autocomplete }
      end
    end
  end

  # ─────────────────────────────────────────────────────────
  # Tenant namespace — Branch operations
  # ─────────────────────────────────────────────────────────
  namespace :tenant do
    # Notifications
    resources :notifications, only: %i[index show] do
      member     { patch :mark_as_read }
      collection { patch :mark_all_as_read }
    end

    # Areas
    resources :areas do
      collection { get :autocomplete }
    end

    # Member management (sales users + tenant users)
    namespace :members do
      resources :users do
        collection { get :autocomplete }
      end
      resources :sales_acquisitions do
        collection { get :autocomplete }
      end
      resources :sales_maintains do
        collection do
          get :autocomplete
          get :areas_autocomplete
        end
      end
      resources :sales_deliveries do
        collection do
          get :autocomplete
          get :areas_autocomplete
        end
      end
      resources :sales_generals do
        collection { get :autocomplete }
      end
    end
  end

  # ─────────────────────────────────────────────────────────
  # API namespace — Mobile app (JWT)
  # ─────────────────────────────────────────────────────────
  namespace :api do
    namespace :v1 do
      # Auth
      devise_scope :user do
        post   "login",  to: "sessions#create"
        delete "logout", to: "sessions#destroy"
      end
      post "refresh",     to: "sessions#refresh"
      get  "check_token", to: "sessions#check_token"

      # Profile
      resource :profile, only: %i[show update destroy] do
        patch :update_password, on: :collection
      end

      # Notifications
      resources :notifications, only: %i[index show] do
        member     { patch :mark_as_read }
        collection { patch :mark_all_as_read }
      end
    end
  end
end
