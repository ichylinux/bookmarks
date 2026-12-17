class Users::TwoFactorAuthenticationController < ApplicationController
  skip_before_action :authenticate_user!
  rate_limit to: AuthRateLimit::LIMIT, within: AuthRateLimit::WINDOW, only: :verify,
             store: AuthRateLimit.store, name: 'otp',
             with: -> { redirect_to users_two_factor_authentication_path, alert: I18n.t('devise.failure.rate_limited') }
  # Per pending user as well, so rotating IPs does not reset the OTP budget.
  rate_limit to: AuthRateLimit::LIMIT, within: AuthRateLimit::WINDOW, only: :verify,
             store: AuthRateLimit.store, name: 'otp-user',
             by: -> { session[:otp_user_id] ? "user:#{session[:otp_user_id]}" : request.remote_ip },
             with: -> { redirect_to users_two_factor_authentication_path, alert: I18n.t('devise.failure.rate_limited') }

  def show
    unless session[:otp_user_id]
      redirect_to new_user_session_path
      return
    end
  end

  def verify
    user = User.find_by(id: session[:otp_user_id])

    unless user
      redirect_to new_user_session_path
      return
    end

    if user.validate_and_consume_otp!(params[:otp_attempt])
      session.delete(:otp_user_id)
      sign_in(user)
      redirect_to after_sign_in_path_for(user)
    else
      flash.now[:alert] = t('two_factor.invalid_code')
      render :show
    end
  end

  private

  def after_sign_in_path_for(resource)
    root_path
  end
end
