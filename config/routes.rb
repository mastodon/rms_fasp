Rails.application.routes.draw do
  mount FaspBase::Engine, at: "/"

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  namespace :fasp do
    namespace :rms do
      namespace :v0 do
        resources :features, only: :index
        resources :media, only: [ :show ] do
          collection do
            resource :batch, only: :create
          end
        end

        resource :namespace, only: :show
      end
      # GET /rms/:namespace/:id.:ext?sig=:sig
      # GET /rms/mastodon-social/vid1234/d/300/240.webp?sig=
      get ":namespace/:id(/*any).:ext", to: "v0/public_media#show", format: false
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  root "fasp_base/homes#show"
end
