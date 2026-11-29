もし /^設定画面を表示します。$/ do
  sign_in user

  begin
    visit '/preferences#portal'
    assert has_selector?('form.preferences-form')
  ensure
    capture
  end
end

もし /^ポータル列数を4列に変更して保存します。$/ do
  select '4列', from: 'ポータル列数'
  page.execute_script(<<~JS)
    document
      .querySelector('select[name="user[preference_attributes][portal_column_count]"]')
      .dispatchEvent(new Event('change', { bubbles: true }));
  JS
  assert_selector '[data-portal-width-list] [data-portal-width-slider]', count: 4, wait: 5
  page.execute_script(<<~JS)
    document.querySelectorAll('[data-portal-width-hidden]').forEach((input) => input.remove());
  JS
  click_on '保存'
  assert has_text?(/設定を保存しました。|Preferences saved\./, wait: 5)
end

ならば /^設定画面を再表示すると4列が選択されています。$/ do
  visit '/preferences#portal'
  assert has_select?('ポータル列数', selected: '4列'),
    'ポータル列数が4列として選択されているはずです'
  capture
end

もし /^設定画面でアカウント削除セクションを表示します。$/ do
  sign_in user
  visit '/preferences#account_deletion'
  assert_selector '.preferences-danger-zone'
  assert_selector '[data-preferences-nav="account_deletion"].preferences-nav__item--active'
  capture
end

もし /^アカウント削除確認画面を表示します。$/ do
  sign_in user
  visit '/account_deletion/new'
  assert_selector 'form.account-deletions-form'
  assert_selector 'input[name="confirmation"]'
  assert_text I18n.t('account_deletions.new.title', locale: :ja)
  capture
end

ならば /^アカウント削除セクションはデンジャーゾーンの配色のままです。$/ do
  within('.preferences-danger-zone') do
    assert_selector '.preferences-danger-zone-heading'
    assert_selector '.preferences-danger-zone-link'
  end
  assert_selector '.preferences-danger-zone'
  capture
end
