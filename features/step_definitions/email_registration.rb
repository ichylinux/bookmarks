def dummy_email_user
  @_dummy_email_user ||= User.find_by!(email: 'dummy_00000000-0000-0000-0000-000000000001@example.com')
end

もし /^仮のメールアドレスのユーザーとして設定画面を開きます。$/ do
  tw = dummy_email_user
  # User#save rejects a dummy email on update, so the shared sign-in helper
  # must not submit the preferences form for this user. Persist locale before
  # the browser session so the page is Japanese. This user also has no portal,
  # so the sign-in redirect has to land on preferences rather than the dashboard.
  preference = tw.preference
  preference.locale = 'ja'
  preference.theme = 'modern'
  preference.save!
  @_current_user = nil
  @_preferences_reset_for = tw.id

  visit '/preferences'
  sign_in tw
  visit '/preferences'
  assert has_selector?('form.preferences-form')
  capture
end

もし /^メールアドレスセクションの 実メールアドレスを登録する リンクを開きます。$/ do
  click_button 'メールアドレス'
  click_link '実メールアドレスを登録する'
  assert has_selector?('h1', exact_text: 'メールアドレスを登録する'), 'メールアドレス登録画面が表示されていません'
  capture
end

もし /^新しいメールアドレスを入力して保存すると、設定画面に保存しましたと表示されます。$/ do
  fill_in 'メールアドレス', with: 'registered-e2e@example.com'
  click_button 'メールアドレスを保存'
  assert has_text?('メールアドレスを保存しました。'), '保存の通知が表示されていません'
  assert has_current_path?('/preferences', ignore_query: true)
  capture
end

もし /^他のユーザーのメールアドレスを入力して保存すると、すでに存在しますと表示されます。$/ do
  fill_in 'メールアドレス', with: user.email
  click_button 'メールアドレスを保存'
  assert has_text?('すでに存在します'), 'メールアドレス重複のエラーが表示されていません'
  assert has_selector?('h1', exact_text: 'メールアドレスを登録する')
  capture
end

ならば /^設定画面にメールアドレスセクションが表示され(ます|ません)。$/ do |shown|
  visit '/preferences'
  assert has_selector?('[data-preferences-nav="appearance"]'), '設定画面が表示されていません'
  if shown == 'ます'
    assert has_selector?('[data-preferences-nav="email"]', exact_text: 'メールアドレス'),
           'メールアドレスセクションが表示されていません'
  else
    assert has_no_selector?('[data-preferences-nav="email"]'), 'メールアドレスセクションが表示されています'
  end
  capture
end

もし /^実メールアドレスを持つユーザーがメールアドレス登録画面を開くと設定画面に戻されます。$/ do
  sign_in user
  visit '/users/email_registration'
  assert has_current_path?('/preferences', ignore_query: true), '設定画面に戻されていません'
  assert has_no_selector?('h1', exact_text: 'メールアドレスを登録する')
  capture
end
