もし /^最初のMastodonガジェットに "([^"]*)" が表示される$/ do |text|
  acc = MastodonAccount.where(user_id: user.id).order(:id).last
  assert acc, 'Mastodonアカウントが作成されているはずです'
  assert_selector("##{acc.gadget_id}", text: text, wait: 15)
end

もし /^Mastodon管理画面を開きます。$/ do
  visit mastodon_accounts_path
  assert has_selector?('table.mastodon_accounts')
  capture
end

もし /^Mastodonアカウント一覧の "([^"]*)" をクリックします。$/ do |action|
  within('table.mastodon_accounts') { click_link(action, exact: true) }
  # 切り替え後は逆の操作が表示される。反映を待ってから次へ進む
  assert has_no_link?(action, exact: true), "#{action.inspect} をクリックしても表示が切り替わりません"
  capture
end

ならば /^Mastodonアカウントは非表示として一覧に残っています。$/ do
  assert has_selector?('table.mastodon_accounts tr.mastodon-account-hidden .mastodon-account-hidden-label',
                       exact_text: '非表示', count: 1)
  capture
end

ならば /^ルートページにMastodonガジェットは表示されません。$/ do
  visit root_path
  assert has_selector?('.gadget')
  assert has_no_selector?('.gadget[id^="mastodon_account_"]', visible: :all)
  capture
end

ならば /^ルートページにMastodonガジェットが表示されます。$/ do
  visit root_path
  assert has_selector?('.gadget[id^="mastodon_account_"]', count: 1)
  capture
end
