def current_otp_code
  ROTP::TOTP.new(@otp_secret).now
end

# The app rejects a code from a 30-second window it already accepted, so a
# second submit within one scenario must forget the window first.
def forget_used_otp_window!
  User.where(id: user.id).update_all(consumed_timestep: nil)
end

もし /^設定画面のセキュリティから二段階認証の設定画面を開きます。$/ do
  sign_in user
  visit '/preferences#security'
  click_link '二段階認証の設定'
  assert has_field?('otp_attempt'), '二段階認証の設定画面が表示されていません'
  @otp_secret = find('code').text.strip
  assert @otp_secret.present?, '二段階認証の秘密鍵が表示されていません'
  capture
end

もし /^表示された秘密鍵から作った認証コードを入力して有効にします。$/ do
  fill_in 'otp_attempt', with: current_otp_code
  click_button '有効にする'
  assert has_text?('二段階認証が有効になりました。'), '有効化の通知が表示されていません'
  assert has_text?('二段階認証は有効です。')
  capture
end

もし /^間違った認証コードを入力すると認証コードが正しくないと表示されます。$/ do
  fill_in 'otp_attempt', with: '000000'
  click_button '有効にする'
  assert has_text?('認証コードが正しくありません。'), '認証コードのエラーが表示されていません'
  capture
end

ならば /^設定画面に二段階認証は(有効|無効)ですと表示されます。$/ do |status|
  visit '/preferences#security'
  within "[data-preferences-panel='security']" do
    assert has_text?("二段階認証は#{status}です。"), "設定画面に二段階認証は#{status}ですと表示されていません"
  end
  capture
end

もし /^ログアウトしてメールアドレスとパスワードでログインすると認証コードを求められます。$/ do
  Capybara.reset_sessions!
  @_current_user = nil

  visit '/users/sign_in'
  fill_in 'user[email]', with: user.email
  fill_in 'user[password]', with: 'testtest'
  find('form.auth-form').find('input[type="submit"], button[type="submit"]').click

  assert has_selector?('h2', exact_text: '二段階認証'), '二段階認証の画面が表示されていません'
  assert has_field?('otp_attempt')
  assert has_button?('認証する')
  capture
end

ならば /^認証コードを入力するとトップページが表示されます。$/ do
  forget_used_otp_window!
  fill_in 'otp_attempt', with: current_otp_code
  click_button '認証する'
  assert has_selector?('.portal', wait: 10), 'ログイン後にトップページが表示されていません'
  assert has_no_field?('otp_attempt')
  capture
end

もし /^認証コードを入力して二段階認証を無効にします。$/ do
  forget_used_otp_window!
  fill_in 'otp_attempt', with: current_otp_code
  click_button '無効にする'
  assert has_text?('二段階認証が無効になりました。'), '無効化の通知が表示されていません'
  capture
end

ならば /^設定に戻るとアカウントとセキュリティのセクションが表示されます。$/ do
  click_link '設定に戻る'
  assert has_selector?('[data-preferences-nav="security"].preferences-nav__item--active', text: 'アカウントとセキュリティ'),
    'アカウントとセキュリティのセクションが選択されていません'
  assert has_selector?('[data-preferences-panel="security"]', visible: true)
  capture
end
