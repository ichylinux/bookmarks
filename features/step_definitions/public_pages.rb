def assert_page_heading(heading)
  assert has_selector?('h1', exact_text: heading), "見出し「#{heading}」が表示されていません"
  capture
end

もし /^ログインしていない状態でトップページを開きます。$/ do
  # Locale is explicit because Accept-Language follows the host.
  # A previous signed-in scenario leaves bookmarksHasLoggedIn in localStorage,
  # and the landing layout then sends a guest to the sign-in page.
  visit '/privacy?locale=ja'
  unless Capybara.current_driver == :rack_test
    page.execute_script(
      'window.localStorage.removeItem(arguments[0])',
      ApplicationHelper::LOGGED_IN_BEFORE_STORAGE_KEY
    )
  end
  visit root_path(locale: 'ja')
  assert has_selector?('main.landing-page'), 'トップページが表示されていません'
  capture
end

ならば /^サービス紹介と登録・ログインへのリンクが表示され、ポータルは表示されません。$/ do
  assert_page_heading '情報整理を、もっとシンプルに'
  assert has_link?('無料ではじめる')
  assert has_link?('アカウントをお持ちの方')
  within '.landing-footer' do
    assert has_link?('プライバシーポリシー')
    assert has_link?('利用規約')
  end
  assert has_no_selector?('.portal'), 'ログインしていないのにポータルが表示されています'
end

もし /^フッターの「([^」]+)」を開くと見出し「([^」]+)」が表示されます。$/ do |link, heading|
  within('.landing-footer') { click_link link }
  assert_page_heading heading
end

もし /^ログインしていない状態で「([^」]+)」を言語「([^」]+)」で開くと見出し「([^」]+)」が表示されます。$/ do |path, locale, heading|
  visit "#{path}?locale=#{locale}"
  assert_page_heading heading
end

もし /^言語切り替えの「English」を押すとトップページが英語で表示されます。$/ do
  within('.landing-lang-switcher') { click_link 'English' }
  assert_page_heading 'Simplify your daily information flow'
end

もし /^言語を指定せずに「([^」]+)」を開くと見出し「([^」]+)」が表示されます。$/ do |path, heading|
  visit path
  assert_page_heading heading
end

もし /^言語切り替えの「日本語」を押すと見出し「([^」]+)」が表示されます。$/ do |heading|
  within('.landing-lang-switcher') { click_link '日本語' }
  assert_page_heading heading
end
