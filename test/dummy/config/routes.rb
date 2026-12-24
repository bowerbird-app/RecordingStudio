Rails.application.routes.draw do
  devise_for :users

  mount FlatPack::Engine => "/flatpack", as: "flatpack"
  mount RecordingStudio::Engine, at: "/recording_studio"

  resources :folders, param: :recording_id, only: [ :index, :show ]
  resources :workspaces, only: [ :index, :show, :new, :create ] do
    resources :pages, controller: :pages, param: :recording_id, only: [ :index, :show, :new, :create, :edit, :update, :destroy ]
  end
  get :tree, to: "tree#index"
  get :orphans, to: "orphans#index"
  resources :events, only: [ :index ]
  get :methods, to: "methods#index"
  get "methods/recordables", to: "methods#recordables", as: :recordable_methods
  get "methods/identity", to: "methods#identity", as: :identity_methods
  get "methods/crud", to: "methods#crud", as: :crud_methods
  get "methods/events", to: "methods#events", as: :event_methods
  get "methods/root", to: "methods#root", as: :root_methods
  get "methods/queries", to: "methods#queries", as: :query_methods
  get "methods/tree", to: "methods#tree", as: :tree_methods
  get "methods/depreciated", to: "methods#depreciated", as: :depreciated_methods
  get :capabilities, to: "capabilities#index"
  get :layout_demo, to: "layout_demo#show"
  get :layout_demo_hooks, to: "layout_demo#hooks"
  get :default_layout_probe, to: "default_layout_probe#plain"
  get :default_layout_probe_filled, to: "default_layout_probe#filled"
  get :default_layout_probe_punctuation, to: "default_layout_probe#punctuation"
  get :default_layout_probe_script_title, to: "default_layout_probe#script_title"
  get :default_layout_probe_seo, to: "default_layout_probe#seo"
  get :default_layout_probe_seo_overrides, to: "default_layout_probe#seo_overrides"
  get :default_layout_probe_document_title, to: "default_layout_probe#document_title"
  get :default_layout_probe_seo_punctuation, to: "default_layout_probe#seo_punctuation"
  get :default_layout_probe_og_description_only, to: "default_layout_probe#og_description_only"
  get :default_layout_probe_loader, to: "default_layout_probe#loader"
  get :default_layout_publishable_probe, to: "default_layout_publishable_probe#show"
  get "gate_deny", to: "gate_deny_demo#show", as: :gate_deny
  match "gate_deny/editor", to: "gate_deny_demo#editor", via: %i[get post patch put delete], as: :gate_deny_editor
  get "gate_deny/plans", to: "gate_deny_demo#plans", as: :gate_deny_plans
  get :layout_demo_chrome_defaults, to: "layout_demo#chrome_defaults"
  get :layout_demo_contract, to: "layout_demo#contract"
  get :layout_demo_page_nav_right, to: "layout_demo#page_nav_right"
  get :layout_demo_page_nav_content_for, to: "layout_demo#page_nav_content_for"
  get :layout_demo_page_nav_both, to: "layout_demo#page_nav_both"
  get :layout_demo_page_nav_left, to: "layout_demo#page_nav_left"
  get :layout_demo_page_nav_left_content_for, to: "layout_demo#page_nav_left_content_for"
  get :layout_demo_page_nav_left_with_back, to: "layout_demo#page_nav_left_with_back"
  get :layout_demo_page_nav_left_after, to: "layout_demo#page_nav_left_after"
  get :layout_demo_page_nav_left_after_with_back, to: "layout_demo#page_nav_left_after_with_back"
  get :layout_demo_background_image, to: "layout_demo#background_image"
  get :layout_demo_default_background, to: "layout_demo#default_background"
  get :layout_demo_background_content_for, to: "layout_demo#background_content_for"
  get :layout_demo_page_width_narrow, to: "layout_demo#page_width_narrow"
  get :layout_demo_page_width_full, to: "layout_demo#page_width_full"
  resources :recordings, only: [ :index, :show ] do
    post :log_event, on: :member
    post :revert, on: :member
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
