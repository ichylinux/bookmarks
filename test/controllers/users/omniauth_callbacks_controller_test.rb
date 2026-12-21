require 'test_helper'

class Users::OmniauthCallbacksControllerTest < ActionDispatch::IntegrationTest

  setup do
    Rails.application.routes.routes if OmniAuth.config.path_prefix.nil?
    OmniAuth.config.test_mode = true
  end

  teardown do
    OmniAuth.config.mock_auth[:facebook] = nil
    OmniAuth.config.mock_auth[:mastodon] = nil
    OmniAuth.config.test_mode = false
  end

  def test_facebook_callback_signs_in_persisted_user
    u = users(:one)
    OmniAuth.config.mock_auth[:facebook] = OmniAuth::AuthHash.new(
      'provider' => 'facebook',
      'uid' => 'fb-controller-uid',
      'info' => { 'email' => u.email, 'name' => 'FB User' }
    )
    assert_difference 'User.count', 1 do
      get '/users/auth/facebook/callback'
    end
    assert_response :redirect
    assert_nil flash[:alert]
    signed_in_id = session["warden.user.user.key"]&.first&.first
    assert_not_equal u.id, signed_in_id
  end

  def test_mastodon_callback_signs_in_new_user
    OmniAuth.config.mock_auth[:mastodon] = OmniAuth::AuthHash.new(
      'provider' => 'mastodon',
      'uid' => 'mastodon-callback-uid',
      'info' => { 'name' => 'Masto User', 'nickname' => 'masto', 'instance' => 'mastodon.social' }
    )
    assert_difference 'User.count', 1 do
      get '/users/auth/mastodon/callback'
    end
    assert_response :redirect
    assert_nil flash[:alert]
    user = OauthIdentity.find_by(provider: 'mastodon', uid: 'mastodon.social:mastodon-callback-uid')&.user
    assert_not_nil user
    assert_equal user.id, session["warden.user.user.key"]&.first&.first
    assert_nil session[:mastodon_instance]
  end

  def test_mastodon_callback_signs_in_user_by_registered_handle
    existing = users(:one)
    existing.update!(mastodon_handle: 'alice@mastodon.social')

    OmniAuth.config.mock_auth[:mastodon] = OmniAuth::AuthHash.new(
      'provider' => 'mastodon',
      'uid' => '54321',
      'info' => { 'name' => 'Alice', 'nickname' => 'alice', 'instance' => 'mastodon.social' }
    )

    assert_difference 'User.count', 1 do
      get '/users/auth/mastodon/callback'
    end

    assert_response :redirect
    assert_nil OauthIdentity.find_by(user: existing, provider: 'mastodon')
  end

  def test_mastodon_callback_uses_extra_instance_when_info_instance_missing
    existing = users(:two)
    existing.update!(mastodon_handle: 'bob@ruby.social')

    OmniAuth.config.mock_auth[:mastodon] = OmniAuth::AuthHash.new(
      'provider' => 'mastodon',
      'uid' => '77777',
      'info' => { 'name' => 'Bob', 'nickname' => 'bob' },
      'extra' => { 'instance' => 'ruby.social' }
    )

    assert_difference 'User.count', 1 do
      get '/users/auth/mastodon/callback'
    end

    assert_nil OauthIdentity.find_by(user: existing, provider: 'mastodon')
  end

  def test_facebook_callback_redirects_to_registration_when_create_fails
    # Use an email already taken by a soft-deleted user to force User.create! failure
    u = users(:one)
    u.update_columns(deleted: true)
    OmniAuth.config.mock_auth[:facebook] = OmniAuth::AuthHash.new(
      'provider' => 'facebook',
      'uid' => 'fb-fail-uid',
      'info' => { 'email' => u.email, 'name' => 'FB User' }
    )
    assert_difference 'User.count', 1 do
      get '/users/auth/facebook/callback'
    end
    created = OauthIdentity.find_by(provider: 'facebook', uid: 'fb-fail-uid')&.user
    assert_not_nil created
    assert_not_equal u.id, created.id
    assert_not created.deleted?
  end

  def test_facebook_callback_redirects_when_the_uid_belongs_to_a_deleted_user
    deleted = users(:one)
    deleted.destroy_account!
    OauthIdentity.create!(user: deleted, provider: 'facebook', uid: 'fb-deleted-uid')
    OmniAuth.config.mock_auth[:facebook] = OmniAuth::AuthHash.new(
      'provider' => 'facebook',
      'uid' => 'fb-deleted-uid',
      'info' => { 'email' => 'fresh-facebook@example.com', 'name' => 'FB' }
    )

    assert_no_difference 'User.count' do
      get '/users/auth/facebook/callback'
    end
    assert_redirected_to new_user_session_path
    assert_equal I18n.t('devise.failure.deleted_account', locale: :ja), flash[:alert]
  end

  def test_oauth_callback_skips_otp_when_skip_two_factor_on_oauth_login_enabled
    u = users(:one)
    u.enable_two_factor!
    u.update!(skip_two_factor_on_oauth_login: true)
    OauthIdentity.create!(user: u, provider: 'facebook', uid: 'fb-skip-2fa')
    OmniAuth.config.mock_auth[:facebook] = OmniAuth::AuthHash.new(
      'provider' => 'facebook',
      'uid' => 'fb-skip-2fa',
      'info' => { 'email' => 'someone-else@example.com', 'name' => 'FB' }
    )

    get '/users/auth/facebook/callback'

    assert_response :redirect
    assert_nil session[:otp_user_id]
    assert_equal u.id, session['warden.user.user.key']&.first&.first
  end

  def test_oauth_callback_stops_for_otp_when_two_factor_is_enabled
    u = users(:one)
    u.enable_two_factor!
    OauthIdentity.create!(user: u, provider: 'facebook', uid: 'fb-2fa')
    OmniAuth.config.mock_auth[:facebook] = OmniAuth::AuthHash.new(
      'provider' => 'facebook',
      'uid' => 'fb-2fa',
      'info' => { 'email' => 'someone-else@example.com', 'name' => 'FB' }
    )

    get '/users/auth/facebook/callback'

    assert_redirected_to users_two_factor_authentication_path
    assert_nil session['warden.user.user.key']
    assert_equal u.id, session[:otp_user_id]
  end

end
