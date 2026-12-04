Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  namespace :api do
    namespace :v1 do
      resources :books, only: %i[index show create destroy], param: :serial_number
      resources :borrowings, only: %i[index create] do
        patch :return, on: :member, action: :return_book
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
