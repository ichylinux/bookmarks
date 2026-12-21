class PreferencesController < ApplicationController
  rate_limit to: AuthRateLimit::LIMIT, within: AuthRateLimit::WINDOW, only: :update,
             store: AuthRateLimit.store, name: 'otp-oauth-skip',
             by: -> { "user:#{current_user.id}" },
             with: -> { redirect_to preferences_path, alert: I18n.t('devise.failure.rate_limited') },
             if: :oauth_skip_otp_verification_request?

  def index
    @user = User.find(current_user.id)
    @user.build_preference unless @user.preference.present?
  end

  def update
    @user = User.find(current_user.id)
    attrs = user_params
    if attrs[:preference_attributes].respond_to?(:key?) && attrs[:preference_attributes].key?(:locale)
      attrs[:preference_attributes][:locale] = attrs[:preference_attributes][:locale].presence
    end

    enabling_oauth_skip = enabling_skip_two_factor_on_oauth_login?(attrs)
    if enabling_oauth_skip && @user.two_factor_enabled? && !@user.validate_and_consume_otp!(oauth_skip_otp_attempt)
      @user.build_preference unless @user.preference.present?
      flash.now[:alert] = t('two_factor.invalid_code')
      render :index, status: :unprocessable_entity
      return
    end

    @user.attributes = attrs

    @user.transaction do
      @user.save!
    end

    flash[:notice] = saved_notice
    redirect_to preferences_path
  end

  private

  def user_params
    permitted = [
      :mastodon_handle,
      :skip_two_factor_on_oauth_login,
      preference_attributes: [
        :id, :theme, :font_size, :use_bookmark, :use_todo, :default_priority, :use_note, :use_calendar, :use_feed_article_histories, :use_bookmarklet, :open_links_in_new_tab, :show_column_nav_buttons, :locale, :portal_column_count, :show_icons,
        { portal_column_widths: [] }
      ]
    ]

    params.require(:user).permit(permitted)
  end

  def enabling_skip_two_factor_on_oauth_login?(attrs, user = @user)
    return false unless attrs.key?(:skip_two_factor_on_oauth_login)

    ActiveModel::Type::Boolean.new.cast(attrs[:skip_two_factor_on_oauth_login]) &&
      !user.skip_two_factor_on_oauth_login?
  end

  def oauth_skip_otp_verification_request?
    return false unless user_signed_in?

    user = User.find(current_user.id)
    raw = params.fetch(:user, ActionController::Parameters.new)
                .permit(:skip_two_factor_on_oauth_login)
                .to_h
                .symbolize_keys
    enabling_skip_two_factor_on_oauth_login?(raw, user) && user.two_factor_enabled?
  end

  def oauth_skip_otp_attempt
    params.dig(:user, :otp_attempt_for_oauth_skip)
  end

  def saved_notice
    candidate = @user.preference&.locale
    if candidate.present? && Preference::SUPPORTED_LOCALES.include?(candidate.to_s)
      I18n.with_locale(candidate.to_sym) { t('preferences.saved') }
    else
      t('preferences.saved')
    end
  end

end
