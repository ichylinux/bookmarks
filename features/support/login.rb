module Login

  def sign_in(user)
    return if current_user&.email == user.email

    if current_user and current_user.email != user.email
      Capybara.reset_sessions!
      @_current_user = nil
      @_preferences_reset_for = nil
    end
    
    visit '/users/sign_in'
    unless has_field?('user[email]', wait: 3)
      # A late response from the previous scenario restored its session cookie.
      Capybara.reset_sessions!
      visit '/users/sign_in'
    end

    fill_in 'user[email]', with: user.email
    fill_in 'user[password]', with: 'testtest'
    find('form.auth-form').find('input[type="submit"], button[type="submit"]').click

    if user.two_factor_enabled?
      totp = ROTP::TOTP.new(user.otp_secret)
      fill_in 'user[otp_attempt]', with: totp.now
      find('input[type="submit"], button[type="submit"]', match: :first).click
    end

    assert has_no_selector?('form[action*="sign_in"]'), 'サインイン後もサインインフォームが表示されています'

    if @_preferences_reset_for != user.id
      reset_preferences_via_browser!
      @_preferences_reset_for = user.id
    end

    @_current_user = user
  end

  def current_user
    @_current_user
  end
end

World(Login)
