Rails.application.routes.draw do
  root "games#new"

  # Auth
  get  "login",  to: "sessions#new"
  post "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  # Join flow (from QR code): /join/:code -> sign up/in with selfie
  get  "join/:code", to: "sessions#join", as: :join
  post "join/:code", to: "sessions#join_create", as: :join_create

  get "selfies/:id", to: "selfies#show", as: :selfie   # players' photos

  # Admin area for managing the global question bank
  get  "admin",        to: "admin/sessions#new",     as: :admin_login
  post "admin",        to: "admin/sessions#create"
  delete "admin/logout", to: "admin/sessions#destroy", as: :admin_logout
  namespace :admin do
    resources :questions do
      patch :move, on: :member   # changes only the order
    end
    resources :games, only: [:index, :destroy]
  end

  resources :games, only: [:new, :create, :show, :destroy] do
    member do
      get  :screen        # projector / big shared screen (public by code)
      get  :host          # host control panel
      get  :play          # player surface
      post :start_game     # closes the lobby, shows the list of players
      post :start_timer    # opens the answer form for 30 seconds
      post :add_decoy     # host adds their own bluff (decoy)
      post :to_voting     # closes writing early
      post :start_voting  # shows the options, opens voting for 45 seconds
      post :reveal        # next step of the results, then scores
      post :next_round
      post :finish
    end

    resources :players, only: [:update, :destroy]   # host corrects a score, removes a player

    resources :rounds, only: [] do
      member do
        post :submit_answer   # player submits a bluff
        post :vote            # player votes for an option
      end
    end
  end
end
