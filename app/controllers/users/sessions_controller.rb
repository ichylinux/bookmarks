class Users::SessionsController < Devise::SessionsController
  rate_limit to: AuthRateLimit::LIMIT, within: AuthRateLimit::WINDOW, only: :create,
             store: AuthRateLimit.store, name: 'session',
             with: -> { redirect_to new_user_session_path, alert: I18n.t('devise.failure.rate_limited') }

  def create
    user = User.find_by(email: sign_in_params[:email])

    if user&.valid_password?(sign_in_params[:password])
      if user.two_factor_enabled?
        session[:otp_user_id] = user.id
        redirect_to users_two_factor_authentication_path
      else
        sign_in(user)
        respond_with user, location: after_sign_in_path_for(user)
      end
    else
      set_flash_message!(:alert, :invalid, authentication_keys: User.human_attribute_name(:email))
      redirect_to new_user_session_path
    end
  end
end
