require 'test_helper'

class PrivacyControllerTest < ActionDispatch::IntegrationTest
  def test_未認証でprivacyは200を返す
    get privacy_path
    assert_response :success
  end

  def test_privacyはランディングページ構造を使う
    get privacy_path
    assert_response :success
    assert_select 'main.landing-page', count: 1
  end

  def test_privacyは日本語ロケールで日本語タイトルを表示する
    get privacy_path
    assert_response :success
    assert_select 'h1', text: 'プライバシーポリシー'
  end

  def test_privacyは英語ロケールで英語タイトルを表示する
    get privacy_path, params: { locale: 'en' }
    assert_response :success
    assert_select 'h1', text: 'Privacy Policy'
  end

  def test_privacyはログイン中でもlocaleパラメータで表示言語を切り替えられる
    user.preference.update!(locale: 'en')
    sign_in user
    get privacy_path, params: { locale: 'ja' }
    assert_response :success
    assert_select 'h1', text: 'プライバシーポリシー'
  end

  def test_privacyは認証リダイレクトしない
    get privacy_path
    assert_response :success
    refute_equal new_user_session_path, response.location
  end

  def test_privacyはセクション見出しを含む
    get privacy_path
    assert_response :success
    assert_select 'h2.policy-section-heading'
  end

  def test_privacyのデータ保持は90日以内の完全削除を説明する
    get privacy_path
    assert_response :success
    assert_match(/90日/, response.body)
    assert_match(/直ちに無効化/, response.body)
  end

  def test_privacy_en_data_retention_describes_90_day_erasure
    get privacy_path, params: { locale: 'en' }
    assert_response :success
    assert_match(/90 days/, response.body)
    assert_match(/deactivated immediately/i, response.body)
  end

  def test_privacyは活動がないことによる無効化と削除を説明する
    get privacy_path
    assert_response :success
    assert_match(/90日以上にわたり活動（.+）が確認できないアカウントは、運営者が無効化することがあります。.+無効化から90日間サーバー上に保持され、保持期間の経過後に完全に削除されます/, response.body)
    assert_match(/活動がないことを理由に無効化したアカウントは、保持期間中に利用者から申し出があれば、運営者が復旧することがあります。利用者自身による復旧の操作はできません/, response.body)
  end

  def test_privacy_en_describes_deactivation_for_inactivity
    get privacy_path, params: { locale: 'en' }
    assert_response :success
    assert_match(/may deactivate an account that has shown no activity .+ for 90 days or more\..+ for 90 days from the deactivation and then permanently erased/, response.body)
    assert_match(/for an account deactivated for inactivity, the operator may restore it if you ask during the retention period\. You cannot restore the account yourself/, response.body)
  end
end
