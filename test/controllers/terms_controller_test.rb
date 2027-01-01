require 'test_helper'

class TermsControllerTest < ActionDispatch::IntegrationTest
  def test_未認証でtermsは200を返す
    get terms_path
    assert_response :success
  end

  def test_termsはランディングページ構造を使う
    get terms_path
    assert_response :success
    assert_select 'main.landing-page', count: 1
  end

  def test_termsは日本語ロケールで日本語タイトルを表示する
    get terms_path
    assert_response :success
    assert_select 'h1', text: '利用規約'
  end

  def test_termsは英語ロケールで英語タイトルを表示する
    get terms_path, params: { locale: 'en' }
    assert_response :success
    assert_select 'h1', text: 'Terms of Service'
  end

  def test_termsはログイン中でもlocaleパラメータで表示言語を切り替えられる
    user.preference.update!(locale: 'en')
    sign_in user
    get terms_path, params: { locale: 'ja' }
    assert_response :success
    assert_select 'h1', text: '利用規約'
  end

  def test_termsは認証リダイレクトしない
    get terms_path
    assert_response :success
    refute_equal new_user_session_path, response.location
  end

  def test_termsはセクション見出しを含む
    get terms_path
    assert_response :success
    assert_select 'h2.policy-section-heading'
  end

  def test_termsのアカウント終了は90日以内の完全削除を説明する
    get terms_path
    assert_response :success
    assert_match(/90日/, response.body)
    assert_match(/直ちに無効化/, response.body)
  end

  def test_terms_en_termination_describes_90_day_removal
    get terms_path, params: { locale: 'en' }
    assert_response :success
    assert_match(/90 days/, response.body)
    assert_match(/deactivated immediately/i, response.body)
  end

  def test_termsは活動がないことによる無効化と削除を説明する
    get terms_path
    assert_response :success
    assert_match(/90日以上にわたり活動（.+）が確認できないアカウントについて、運営者は、活動がないことを理由にアカウントを無効化することができます。.+無効化から90日間の保持期間の経過後に完全に削除されます/, response.body)
    assert_match(/経過後に完全に削除されます。保持期間中に利用者から申し出があれば、運営者がアカウントを復旧することがあります。利用者自身による復旧の操作はできません/, response.body)
  end

  def test_terms_en_describes_deactivation_for_inactivity
    get terms_path, params: { locale: 'en' }
    assert_response :success
    assert_match(/no activity .+ for 90 days or more, the operator may deactivate it on the grounds of inactivity\..+permanently removed after a retention period of 90 days from the deactivation/, response.body)
    assert_match(/from the deactivation\. If you ask during the retention period, the operator may restore the account\. You cannot restore the account yourself/, response.body)
  end
end
