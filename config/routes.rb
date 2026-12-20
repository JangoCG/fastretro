Rails.application.routes.draw do
  root "landing_page#show"

  resources :trusted_types_reports, only: :create, constraints: ->(request) { request.media_type == "application/csp-report" }

  resources :users, only: %i[ show edit update destroy ] do
    scope module: :users do
      resource :role, only: :update
      filter_path_parameters :token, :email_address_token do
        resources :email_addresses, param: :token, only: %i[ new create ] do
          resource :confirmation, only: %i[ show create ], module: :email_addresses
        end
      end
    end
  end
  resources :retros do
    scope module: :retros do
      resource :waiting_room, only: :show
      resource :action_review, only: :show
      resource :brainstorming, only: :show
      resource :grouping, only: :show
      resource :voting, only: :show
      resource :discussion, only: :show
      resource :discussion_item, only: :update
      resource :complete, only: :show
      resource :export, only: :show
      resource :start, only: :create
      resource :action_review_selection, only: :create
      resource :finished, only: :update
      resource :finish_brainstorming, only: :create
      resource :phase_transition, only: :create
      resource :phase_back, only: :create
      resources :feedback_groups, only: %i[create destroy] do
        delete :remove_feedback, on: :collection
      end
      resources :votes, only: %i[create destroy]
      resources :balloon_pops, only: :create
      resources :participants, only: [] do
        resource :role, only: :update, module: :participants
      end
      resource :highlight, only: %i[update destroy]
      resource :music, only: :update
      resource :jira_export, only: :create
    end
    resources :feedbacks, only: %i[ new create show edit update destroy ] do
      resource :publish, only: :create, module: :feedbacks
      resource :category, only: :update, module: :feedbacks
    end
    resources :actions, only: %i[ new create show edit update destroy ] do
      resource :publish, only: :create, module: :actions
      resource :completion, only: :update, module: :actions
    end
  end

  # Account settings
  namespace :account do
    resource :cancellation, only: :create
    resource :join_code, only: %i[ show edit update destroy ]
    resource :settings, only: %i[ show update ]
    resource :subscription, only: %i[ show create ]
    resource :billing_portal, only: :show
    resource :jira_integration, only: %i[ show create update destroy ]
  end

  filter_path_parameters :code do
    # Join codes for multi-account
    get "join/:code", to: "join_codes#new", as: :join
    post "join/:code", to: "join_codes#create"

    # Retro invite links (combines join code + retro access)
    get "invite/:code/retro/:retro_id", to: "retros/invites#show", as: :retro_invite
    post "invite/:code/retro/:retro_id", to: "retros/invites#create"
  end

  # User verifications
  namespace :users do
    resources :verifications, only: %i[ new create ]
  end

  # Session management with magic links and passkeys
  resource :session do
    scope module: :sessions do
      filter_path_parameters :id do
        resources :transfers
      end
      resource :magic_link do
        post :resend, on: :member
      end
      resource :menu
      resource :passkey, only: :create
    end
  end

  get "/signup", to: redirect("/signup/new")
  get "/landing_page", to: redirect("/")

  # Signup flow
  resource :signup, only: %i[ new create ] do
    collection do
      scope module: :signups, as: :signup do
        resource :completion, only: %i[ new create ]
      end
    end
  end

  # Tenanted entry point (after account switch)
  resource :landing, only: :show

  # My namespace for nav menu and user-specific resources
  namespace :my do
    resource :menu
    resource :passkey_challenge, only: :create
    resources :passkeys, except: %i[ show new ]
  end

  # Site feedback (app feedback from users)
  resource :site_feedback, only: %i[new create]

  # Health check
  get "up", to: "rails/health#show", as: :rails_health_check
  get "hotcellz", to: "hot_cell/health#show"
  get "hotcellz/test", to: "hot_cell/diagnostics#show"

  # SEO
  get "sitemap.xml", to: "sitemaps#show", as: :sitemap, defaults: { format: :xml }
  get "favicon.ico", to: redirect("/icon.png")

  # Legal pages
  get "imprint", to: "legal#imprint", as: :imprint
  get "privacy_policy", to: "legal#privacy_policy", as: :privacy_policy
  get "privacy-policy", to: redirect("/privacy_policy")
  get "privacy", to: redirect("/privacy_policy")

  # Blog
  get "blog", to: "blog#index", as: :blog
  get "blog/:id", to: "blog#show", as: :blog_post
  get "shoutouts", to: "shoutouts#index", as: :shoutouts

  # Alternative pages (SEO)
  get "alternative/easyretro", to: "alternatives#easyretro", as: :alternative_easyretro
  get "alternative/parabol", to: "alternatives#parabol", as: :alternative_parabol
  get "alternative/metroretro", to: "alternatives#metroretro", as: :alternative_metroretro
  get "alternative/teamretro", to: "alternatives#teamretro", as: :alternative_teamretro
  get "alternative/quickretro", to: "alternatives#quickretro", as: :alternative_quickretro
  get "alternative/reetro", to: "alternatives#reetro", as: :alternative_reetro
  get "alternative/funretro", to: "alternatives#funretro", as: :alternative_funretro
  get "retro/create", to: redirect("/retros/new")

  # Admin
  namespace :admin do
    mount MissionControl::Jobs::Engine, at: "/jobs"
    resource :stats, only: :show
    resource :test_exception, only: :create
    resources :accounts, only: :edit do
      resource :billing_waiver, only: [ :create, :destroy ]
    end
  end

  # Stripe webhooks
  post "stripe/webhooks", to: "stripe/webhooks#create"

  # Authenticate and validate blobs before Active Storage issues a direct-upload URL.
  post "rails/active_storage/direct_uploads", to: "rich_text_uploads#create"
end
