class Users::TwoFactorSetupController < ApplicationController
  # enable and disable both check an OTP; cap the guesses per signed-in user.
  rate_limit to: AuthRateLimit::LIMIT, within: AuthRateLimit::WINDOW, only: %i[enable disable],
             store: AuthRateLimit.store, name: 'otp-setup',
             by: -> { "user:#{current_user.id}" },
             with: -> { redirect_to users_two_factor_setup_path, alert: I18n.t('devise.failure.rate_limited') }

  def show
    if current_user.two_factor_enabled?
      render :enabled
    else
      current_user.regenerate_otp_secret!
      @qr_code = generate_qr_code(current_user.otp_provisioning_uri)
      render :setup
    end
  end

  def enable
    if current_user.validate_and_consume_otp!(params[:otp_attempt])
      current_user.enable_two_factor!
      redirect_to users_two_factor_setup_path, notice: t('two_factor.enabled')
    else
      @qr_code = generate_qr_code(current_user.otp_provisioning_uri)
      flash.now[:alert] = t('two_factor.invalid_code')
      render :setup
    end
  end

  def disable
    unless current_user.validate_and_consume_otp!(params[:otp_attempt])
      flash.now[:alert] = t('two_factor.invalid_code')
      render :enabled, status: :unprocessable_entity
      return
    end

    current_user.disable_two_factor!
    redirect_to users_two_factor_setup_path, notice: t('two_factor.disabled')
  end

  private

  def generate_qr_code(uri)
    qrcode = RQRCode::QRCode.new(uri)
    qrcode.as_svg(
      offset: 0,
      color: '000',
      shape_rendering: 'crispEdges',
      module_size: 4,
      standalone: true
    )
  end
end
