def navigate_to_bookmarklet_gadget_column!
  return if has_selector?('#bookmarklet_gadget', visible: true, wait: 1)

  all('button.portal-column-tab').each do |tab|
    tab.click
    return if has_selector?('#bookmarklet_gadget', visible: true, wait: 1)
  end
end

def click_bookmarklet_gadget_new_link
  el = find('#bookmarklet_gadget .bookmarklet-gadget-new-link', visible: :all)
  page.execute_script('arguments[0].click()', el)
end

もし /^設定画面で ブックマークレットを表示する にチェックを入れます。$/ do
  sign_in user
  visit '/preferences#gadgets'
  check 'ブックマークレットを表示する'
  capture
  click_on '保存'
  assert has_text?('設定を保存しました。')
end

もし /^ブックマークレットガジェットが表示されたルートページを開きます。$/ do
  sign_in user unless @bookmarklet_signed_in
  @bookmarklet_signed_in = true
  visit root_path
  navigate_to_bookmarklet_gadget_column!
  assert has_selector?('#bookmarklet_gadget', visible: true)
  capture
end

もし /^ブックマークレット追加リンクをクリックしてダイアログを開きます。$/ do
  click_bookmarklet_gadget_new_link
  assert has_selector?('dialog#bookmarklet-new-dialog[open]', visible: :all, wait: 5)
  assert wait_until { page.evaluate_script('document.activeElement && document.activeElement.id') == 'bookmarklet_url' },
         'ダイアログを開いたときに URL 欄にフォーカスがありません'
  capture
end

もし /^ブックマークレットダイアログに URL とタイトルを入力します。$/ do
  @bookmarklet_url = 'https://example.com/bookmarklet-e2e'
  @bookmarklet_title = 'ブックマークレット E2E テスト'
  within 'dialog#bookmarklet-new-dialog' do
    fill_in 'bookmarklet[url]', with: @bookmarklet_url
    fill_in 'bookmarklet[title]', with: @bookmarklet_title
  end
  capture
end

もし /^ダイアログの登録ボタンをクリックすると、ブックマークレットガジェットに表示されるようになります。$/ do
  within 'dialog#bookmarklet-new-dialog' do
    click_on '登録'
  end
  assert wait_until { has_selector?('#bookmarklet_gadget a', text: @bookmarklet_title, wait: 1) },
         'ブックマークレットガジェットに新しい項目が表示されていません'
  assert has_no_selector?('dialog#bookmarklet-new-dialog[open]', visible: :all)
  capture
end

もし /^ブックマークレット管理ページで登録した項目が表示されています。$/ do
  visit bookmarklets_path unless current_path == bookmarklets_path
  assert has_link?(@bookmarklet_title, href: @bookmarklet_url)
  capture
end

もし /^ブックマークレット管理ページで読了の絞り込みを選びます。$/ do
  visit bookmarklets_path unless current_path == bookmarklets_path
  choose '読了'
  assert has_link?(@bookmarklet_title, href: @bookmarklet_url, wait: 5)
  capture
end

もし /^ブックマークレットガジェットで登録した項目を読了します。$/ do
  resize_browser_window(390, 844)
  visit root_path
  navigate_to_bookmarklet_gadget_column!
  entry = find('#bookmarklet_gadget .bookmarklet-gadget-entry', text: @bookmarklet_title,
                                                               match: :first, visible: :all)
  # モバイル幅ではリンクをタップすると遷移してしまうため、読了ボタンは常時表示されている
  btn = entry.find('.bookmarklet-mark-read-btn', text: '読了', visible: true)
  btn.click
  assert wait_until { has_no_selector?('#bookmarklet_gadget a', text: @bookmarklet_title, wait: 5) },
         '読了後もガジェットに項目が残っています'
  capture
end

もし /^ブックマークレット管理ページで登録した項目を削除します。$/ do
  visit bookmarklets_path
  accept_confirm do
    within 'table.feeds' do
      click_on '削除', match: :first
    end
  end
  assert has_no_link?(@bookmarklet_title, href: @bookmarklet_url)
  capture
end

ならば /^ブックマークレットガジェットに登録した項目が表示されていません。$/ do
  visit root_path
  navigate_to_bookmarklet_gadget_column!
  assert has_no_selector?('#bookmarklet_gadget a', text: @bookmarklet_title)
  capture
end
