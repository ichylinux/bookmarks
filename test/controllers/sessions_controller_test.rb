require 'test_helper'

class SessionsControllerTest < ActionDispatch::IntegrationTest

  def test_password_sign_in_still_requires_otp_when_oauth_skip_enabled
    user.enable_two_factor!
    user.update!(skip_two_factor_on_oauth_login: true)

    post user_session_path, params: { user: { email: user.email, password: 'testtest' } }

    assert_redirected_to users_two_factor_authentication_path
    assert_equal user.id, session[:otp_user_id]
  end

  # AUTHI18N-01: Sign-in page renders in Japanese (default locale)
  def test_サインインページが日本語でレンダリングされる
    get new_user_session_path
    assert_response :success
    assert_select 'html[lang=?]', 'ja'
    assert_select 'body.auth-flow'
    assert_select '.auth-intro', text: I18n.t('landing.auth.sign_in_intro', locale: :ja)
    assert_select 'input[type=submit][value=?]',
      I18n.t('devise.sessions.new.sign_in', locale: :ja)
  end

  # AUTHI18N-01: Sign-in page renders in English via Accept-Language
  def test_サインインページが英語でレンダリングされる
    get new_user_session_path, headers: { 'Accept-Language' => 'en' }
    assert_response :success
    assert_select 'html[lang=?]', 'en'
    assert_select '.auth-intro', text: I18n.t('landing.auth.sign_in_intro', locale: :en)
    assert_select 'input[type=submit][value=?]',
      I18n.t('devise.sessions.new.sign_in', locale: :en)
  end

  # AUTHI18N-01 + AUTHI18N-03: Failed sign-in flash appears in Japanese
  def test_サインイン失敗時のflashが日本語で表示される
    post user_session_path,
      params: { user: { email: user.email, password: 'wrongpass' } }
    assert_redirected_to new_user_session_path
    follow_redirect!
    expected = I18n.t('devise.sessions.invalid',
      authentication_keys: User.human_attribute_name(:email, locale: :ja),
      locale: :ja)
    assert_select '.flash-alert', text: expected
    assert_select '.flash-alert button.flash-dismiss[data-dismiss-flash][aria-label=?]',
      I18n.t('flash.dismiss', locale: :ja), count: 1
  end

  # AUTHI18N-03: Failed sign-in flash appears in English
  def test_サインイン失敗時のflashが英語で表示される
    post user_session_path,
      params: { user: { email: user.email, password: 'wrongpass' } },
      headers: { 'Accept-Language' => 'en' }
    assert_redirected_to new_user_session_path
    get new_user_session_path, headers: { 'Accept-Language' => 'en' }
    expected = I18n.t('devise.sessions.invalid',
      authentication_keys: User.human_attribute_name(:email, locale: :en),
      locale: :en)
    assert_select '.flash-alert', text: expected
    assert_select '.flash-alert button.flash-dismiss[data-dismiss-flash][aria-label=?]',
      I18n.t('flash.dismiss', locale: :en), count: 1
  end

  def test_サインアウト時のflashが日本語で表示される
    sign_in user
    delete destroy_user_session_path
    assert_response :redirect
    assert_equal I18n.t('devise.sessions.signed_out', locale: :ja), flash[:notice]
  end

  def test_サインアウト時のflashが英語で表示される
    user.preference.update!(locale: 'en')
    sign_in user
    delete destroy_user_session_path, headers: { 'Accept-Language' => 'en-US,en;q=0.9,ja;q=0.8' }
    assert_response :redirect
    assert_equal I18n.t('devise.sessions.signed_out', locale: :en), flash[:notice]
  end

  def test_サインインページにMastodonインスタンス入力が表示される
    get new_user_session_path
    assert_response :success
    assert_select 'form[action=?][method=post]', user_mastodon_instance_path
    assert_select 'form.auth-oauth-mastodon-form[data-mastodon-instance-storage-key=?]',
      ApplicationHelper::MASTODON_INSTANCE_STORAGE_KEY
    assert_select 'input#mastodon_instance[name=instance][required]'
    assert_select 'button.auth-oauth-btn--mastodon[type=submit] .auth-oauth-btn__label',
      text: I18n.t('devise.shared.omniauth.mastodon.sign_in', locale: :ja)
    assert_select 'button.auth-oauth-btn--mastodon .auth-oauth-btn__icon svg'
    assert_select 'label[for=mastodon_instance]',
      text: I18n.t('devise.shared.omniauth.mastodon.instance_label', locale: :ja)
  end

  def test_サインインページのMastodonインスタンス入力が英語で表示される
    get new_user_session_path, headers: { 'Accept-Language' => 'en' }
    assert_response :success
    assert_select 'button.auth-oauth-btn--mastodon[type=submit] .auth-oauth-btn__label',
      text: I18n.t('devise.shared.omniauth.mastodon.sign_in', locale: :en)
    assert_select 'label[for=mastodon_instance]',
      text: I18n.t('devise.shared.omniauth.mastodon.instance_label', locale: :en)
  end

  def test_サインアップページにMastodonインスタンス入力が表示される
    get new_user_registration_path
    assert_response :success
    assert_select 'form[action=?][method=post]', user_mastodon_instance_path
    assert_select 'input#mastodon_instance[name=instance]'
  end

  def test_login_attempts_are_rate_limited
    AuthRateLimit.store.clear
    10.times do
      post user_session_path, params: { user: { email: 'nobody@example.com', password: 'wrong' } }
      assert_redirected_to new_user_session_path
    end

    post user_session_path, params: { user: { email: 'nobody@example.com', password: 'wrong' } }
    assert_redirected_to new_user_session_path
    assert_equal I18n.t('devise.failure.rate_limited', locale: :ja), flash[:alert]
  end

  def test_successful_sign_ins_from_one_ip_are_not_rate_limited
    (AuthRateLimit::LIMIT + 2).times do
      post user_session_path, params: { user: { email: user.email, password: 'testtest' } }
      assert_redirected_to root_path
      delete destroy_user_session_path
    end
  end

  def test_failures_for_one_email_do_not_block_another_email_from_the_same_ip
    AuthRateLimit::LIMIT.times do
      post user_session_path, params: { user: { email: 'nobody@example.com', password: 'wrong' } }
    end

    post user_session_path, params: { user: { email: user.email, password: 'testtest' } }
    assert_redirected_to root_path
  end

  def test_failures_for_one_email_are_limited_across_ips
    AuthRateLimit::LIMIT.times do |i|
      post user_session_path, params: { user: { email: user.email, password: 'wrong' } },
                              headers: { 'REMOTE_ADDR' => "203.0.113.#{i + 1}" }
    end

    post user_session_path, params: { user: { email: user.email, password: 'testtest' } },
                            headers: { 'REMOTE_ADDR' => '203.0.113.200' }
    assert_redirected_to new_user_session_path
    assert_equal I18n.t('devise.failure.rate_limited', locale: :ja), flash[:alert]
  end

  def test_failures_from_one_ip_across_many_emails_are_limited
    AuthRateLimit::IP_LIMIT.times do |i|
      post user_session_path, params: { user: { email: "nobody#{i}@example.com", password: 'wrong' } }
    end

    post user_session_path, params: { user: { email: user.email, password: 'testtest' } }
    assert_redirected_to new_user_session_path
    assert_equal I18n.t('devise.failure.rate_limited', locale: :ja), flash[:alert]
  end

  def test_サインイン画面は保存済みテーマを読みサーバーはテーマクラスを描画しない
    get new_user_session_path
    assert_response :success
    assert_auth_page_reads_stored_theme
  end

  private

  def assert_auth_page_reads_stored_theme
    assert_select 'body.auth-flow'
    assert_select 'body.font-size-medium'
    assert_select 'body.no-icons', count: 0
    Preference::THEME_IDS.each do |theme|
      assert_select "body.#{theme}", count: 0
    end

    body = response.body
    key = ApplicationHelper::THEME_STORAGE_KEY
    reader_at = body.index("localStorage.getItem('#{key}')")
    header_at = body.index('id="header"')
    assert reader_at, 'auth page should read the stored theme'
    assert header_at, 'auth page should render the header'
    assert_operator reader_at, :<, header_at

    reader = body[reader_at...header_at]
    assert_includes reader, 'classList.add'
    Preference::THEME_IDS.each do |theme_id|
      assert_includes reader, "stored === '#{theme_id}'"
    end
    assert_not_includes body, "localStorage.setItem('#{key}'"

    body_tag_end = body.index('>', body.index('<body'))
    assert_match(/\A\s*<script\b/, body[(body_tag_end + 1)..reader_at])
  end

end
