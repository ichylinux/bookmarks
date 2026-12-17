require 'test_helper'

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  def test_devise_registration_destroy_does_not_hard_delete
    account = users(:one)
    sign_in account

    assert_no_difference 'User.count' do
      delete user_registration_path
    end

    assert_redirected_to new_account_deletion_path
    assert_not account.reload.deleted?
  end

  def test_新規登録ページが日本語で補助文言を表示する
    get new_user_registration_path
    assert_response :success
    assert_select 'html[lang=?]', 'ja'
    assert_select 'body.auth-flow'
    assert_select '.auth-intro', text: I18n.t('landing.auth.sign_up_intro', locale: :ja)
    assert_select 'input[type=submit][value=?]', I18n.t('devise.registrations.new.sign_up', locale: :ja)
    assert_select 'input[type=email]'
    assert_select 'input[type=email][autofocus]', 0
  end

  def test_新規登録ページが英語で補助文言を表示する
    get new_user_registration_path, headers: { 'Accept-Language' => 'en-US,en;q=0.9,ja;q=0.8' }
    assert_response :success
    assert_select 'html[lang=?]', 'en'
    assert_select '.auth-intro', text: I18n.t('landing.auth.sign_up_intro', locale: :en)
    assert_select 'input[type=submit][value=?]', I18n.t('devise.registrations.new.sign_up', locale: :en)
    assert_select 'input[type=email]'
    assert_select 'input[type=email][autofocus]', 0
  end

  def test_新規登録完了フラッシュが日本語トーンで表示される
    post user_registration_path, params: {
      user: {
        email: "new-ja-#{SecureRandom.hex(4)}@example.com",
        password: 'password123',
        password_confirmation: 'password123'
      }
    }
    assert_redirected_to root_path
    follow_redirect!
    assert_select '.flash-notice', text: I18n.t('devise.registrations.signed_up', locale: :ja)
  end

  def test_新規登録完了フラッシュが英語トーンで表示される
    post user_registration_path,
         params: {
           user: {
             email: "new-en-#{SecureRandom.hex(4)}@example.com",
             password: 'password123',
             password_confirmation: 'password123'
           }
         },
         headers: { 'Accept-Language' => 'en-US,en;q=0.9,ja;q=0.8' }
    assert_redirected_to root_path
    follow_redirect!
    assert_select '.flash-notice', text: I18n.t('devise.registrations.signed_up', locale: :en)
  end

  def test_サインアップ画面は保存済みテーマを読みサーバーはテーマクラスを描画しない
    get new_user_registration_path
    assert_response :success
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
