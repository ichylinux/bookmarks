require 'uri'

def navigate_to_bookmark_gadget_column!
  return if has_selector?('#bookmark_gadget', visible: true, wait: 1)

  all('button.portal-column-tab').each do |tab|
    tab.click
    return if has_selector?('#bookmark_gadget', visible: true, wait: 1)
  end
end

def click_bookmark_gadget_new_link
  within '#bookmark_gadget' do
    header = find('.title--gadget-with-icon[data-gadget-icon="bookmark"]')
    unless header[:class].to_s.include?('title--gadget-actions-visible')
      find('.gadget-title-text').click
    end
  end
  el = find('#bookmark_gadget .bookmark-gadget-new-link', visible: :all)
  page.execute_script('arguments[0].click()', el)
end

もし /^ブックマーク管理画面を開き、ブックマーク追加用のアイコンをクリックします。$/ do
  sign_in user
  visit bookmarks_path
  assert has_selector?('.breadcrumbs')
  assert has_selector?('a.breadcrumbs-action-btn')
  find('a.breadcrumbs-action-btn[title="ブックマークを追加"]').click
  assert has_selector?('form')
  capture
end

もし /^URLを入力し、「URLから取得」ボタンでサイトのタイトルを取得します。$/ do
  # The app refuses loopback fetches, so the title comes from a public URL stub.
  @bookmark_url = 'https://example.com/bookmark-e2e'
  WebMock.stub_request(:get, @bookmark_url).to_return(
    status: 200,
    body: '<html><head><title>E2E Bookmark</title></head></html>',
    headers: { 'Content-Type' => 'text/html' }
  )
  fill_in 'bookmark[url]', with: @bookmark_url
  click_button 'URLから取得'
  assert wait_until { find('#bookmark_title').value.present? }, 'URLからタイトルが取得されていません'
  @bookmark_title = find('#bookmark_title').value
  capture
end

もし /^ブックマークを追加ボタンをクリックしてブックマークを保存すると、トップページに表示されるようになります。$/ do
  click_on 'ブックマークを追加'
  # 保存(POST→リダイレクト)の完了を待ってから遷移する。待たないと visit が
  # 送信中のフォームをキャンセルし、ブックマークが保存されないことがある。
  assert has_current_path?(bookmarks_path, ignore_query: true, wait: 10),
         'ブックマークの保存後に一覧画面へ遷移していません'
  assert has_link?(@bookmark_title, wait: 5), '保存したブックマークが一覧に表示されていません'
  visit '/'
  assert has_selector?('.root-bookmarks', text: @bookmark_title, wait: 10),
         'トップページのブックマークガジェットに保存したブックマークが表示されていません'
  capture
end

もし /^ブックマークガジェットが表示されたモバイル版ルートページを開きます。$/ do
  sign_in user
  ensure_mobile_viewport!
  visit root_path
  navigate_to_bookmark_gadget_column!
  assert has_selector?('#bookmark_gadget', visible: true)
  capture
end

もし /^ブックマークガジェットのヘッダをタップして操作を表示します。$/ do
  within '#bookmark_gadget' do
    find('.gadget-title-text').click
    assert has_selector?('.title--gadget-actions-visible')
  end
  capture
end

もし /^ブックマーク追加リンクをタップしてダイアログを開きます。$/ do
  click_bookmark_gadget_new_link
  assert has_selector?('dialog#bookmark-new-dialog[open]', visible: :all, wait: 5)
  capture
end

もし /^ダイアログの ブックマークを追加 ボタンをクリックしてブックマークを保存すると、ブックマークガジェットに表示されるようになります。$/ do
  within '.bookmark-new-dialog__form' do
    click_on 'ブックマークを追加'
  end
  assert wait_until { has_selector?('#bookmark_gadget .root-bookmarks', text: @bookmark_title) },
         'ブックマークガジェットに新しいブックマークが表示されていません'
  capture
end
