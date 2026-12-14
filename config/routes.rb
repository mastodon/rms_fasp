Rails.application.routes.draw do
  mount FaspBase::Engine, at: "/"

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  namespace :fasp do
    namespace :rms do
      namespace :v0 do
        resources :features, only: :index
        resources :media, only: [ :show, :destroy ] do
          collection do
            resource :batch, only: :create
          end
        end

        # GET /rms/:namespace/:id/:sig.:ext
        get "p/:namespace/:id/:sig(/*any).:ext", to: "public_media#show", format: false
        resource :namespace, only: :show
      end
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  root "fasp_base/homes#show"
end
