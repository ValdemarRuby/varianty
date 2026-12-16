Rails.application.routes.draw do
  root "games#new"

  # Auth
  get  "login",  to: "sessions#new"
  post "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  # Join flow (from QR code): /join/:code -> sign up/in with selfie
  get  "join/:code", to: "sessions#join", as: :join
  post "join/:code", to: "sessions#join_create", as: :join_create

  # Admin area for managing the global question bank
  get  "admin",        to: "admin/sessions#new",     as: :admin_login
  post "admin",        to: "admin/sessions#create"
  delete "admin/logout", to: "admin/sessions#destroy", as: :admin_logout
  namespace :admin do
    resources :questions
  end

  resources :games, only: [:new, :create, :show] do
    member do
      get  :screen        # projector / big shared screen (public by code)
      get  :host          # host control panel
      get  :play          # player surface
      post :start_round
      post :add_decoy     # host adds their own bluff (decoy)
      post :to_voting
      post :reveal        # compute scores, show results
      post :next_round
      post :finish
    end

    resources :rounds, only: [] do
      member do
        post :submit_answer   # player submits a bluff
        post :vote            # player votes for an option
      end
    end
  end
end
