class Users::SessionsController < Devise::SessionsController
  # Only failed attempts count, keyed by email and by IP (see AuthRateLimit),
  # so successful sign-ins behind a shared IP never lock anyone out.
  def create
    counters = AuthRateLimit.sign_in_counters(request.remote_ip, sign_in_params[:email])
    if AuthRateLimit.blocked?(counters)
      redirect_to new_user_session_path, alert: I18n.t('devise.failure.rate_limited')
      return
    end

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
      AuthRateLimit.record_failure(counters)
      set_flash_message!(:alert, :invalid, authentication_keys: User.human_attribute_name(:email))
      redirect_to new_user_session_path
    end
  end
end
