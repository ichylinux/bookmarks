require 'test_helper'

class FeedsControllerTest < ActionDispatch::IntegrationTest

  def test_一覧
    sign_in user
    get feeds_path
    assert_response :success
    assert_equal '/feeds', path
  end

  def test_一覧が日本語ロケールでフィードUIを表示しコンテンツは変わらない
    feed = feed_of(user)
    user.preference.update!(locale: 'ja')
    sign_in user
    get feeds_path

    assert_response :success
    assert_select 'html[lang=?]', 'ja'
    assert_select '.actions a', text: '追加', count: 1
    assert_select 'th', text: 'サイト名'
    assert_select 'th', text: '表示件数'
    assert_select 'th', text: 'フィードURL'
    assert_select 'th', text: '操作'
    assert_select 'td', text: feed.title
    assert_select 'div.feed_url a[href=?][target=?][rel=?]', feed.feed_url, '_blank', 'noopener noreferrer', text: feed.feed_url
    assert_select 'a', text: '編集'
    assert_select 'a', text: '削除'
  end

  def test_一覧が英語ロケールでフィードUIを表示しコンテンツは変わらない
    feed = feed_of(user)
    user.preference.update!(locale: 'en')
    sign_in user
    get feeds_path

    assert_response :success
    assert_select 'html[lang=?]', 'en'
    assert_select '.actions a', text: 'Add', count: 1
    assert_select 'th', text: 'Site name'
    assert_select 'th', text: 'Display count'
    assert_select 'th', text: 'Feed URL'
    assert_select 'th', text: 'Actions'
    assert_select 'td', text: feed.title
    assert_select 'div.feed_url a[href=?][target=?][rel=?]', feed.feed_url, '_blank', 'noopener noreferrer', text: feed.feed_url
    assert_select 'a', text: 'Edit'
    assert_select 'a', text: 'Delete'
  end

  def test_空の一覧が英語ロケールで翻訳される
    Feed.where(user_id: user.id).delete_all
    user.preference.update!(locale: 'en')
    sign_in user
    get feeds_path

    assert_response :success
    assert_select 'div', text: 'No feeds have been added.'
  end

  def test_他人のフィードは参照できない
    sign_in user
    assert feed = Feed.where('user_id <> ?', user).first

    get feed_path(feed)
    assert_response :not_found
  end

  def test_追加
    sign_in user
    get new_feed_path
    assert_response :success
    assert_equal '/feeds/new', path
  end

  def test_追加フォームが英語ロケールでJS用data属性と作成ボタンを表示する
    user.preference.update!(locale: 'en')
    sign_in user
    get new_feed_path

    assert_response :success
    assert_select '.actions a', text: 'Back to list', count: 1
    assert_select 'button[data-feed-url-required-message=?]', 'Enter the feed URL first.', count: 1
    assert_select 'button[data-feed-fetch-failed-message=?]', 'Could not fetch the feed.', count: 1
    assert_select 'button', text: 'Fetch From Feed', count: 1
    assert_select 'input[type=submit][value=?]', 'Create', count: 1
  end

  def test_登録
    sign_in user
    post feeds_path, params: { feed: feed_params }
    assert_response :redirect
  end

  def test_編集
    assert feed = feed_of(user)

    sign_in user
    get edit_feed_path(feed)
    assert_response :success
    assert_equal "/feeds/#{feed.id}/edit", path
  end

  def test_編集フォームが日本語ロケールでJS用data属性と更新ボタンを表示する
    feed = feed_of(user)
    user.preference.update!(locale: 'ja')
    sign_in user
    get edit_feed_path(feed)

    assert_response :success
    assert_select '.actions a', text: '一覧に戻る', count: 1
    assert_select 'button[data-feed-url-required-message=?]', 'フィードURLを先に入力してください。', count: 1
    assert_select 'button[data-feed-fetch-failed-message=?]', 'フィードを取得できませんでした。', count: 1
    assert_select 'button', text: 'フィードから取得', count: 1
    assert_select 'input[type=submit][value=?]', '更新', count: 1
  end

  def test_ウェルカムのフィード読込とエラー文言が英語ロケールでserver_rendered_data属性から供給される
    feed = feed_of(user)
    feed.update!(title: '日本語フィード 17-04')
    user.preference.update!(locale: 'en')
    sign_in user
    get root_path

    assert_response :success
    assert_select "#feed_#{feed.id}[data-fetch-failed-message=?]", 'Could not fetch the feed.', count: 1
    assert_select "#feed_#{feed.id} .title", text: feed.title, count: 1
    assert_select "#feed_#{feed.id} ol li span", text: 'Loading feed...', count: 1
  end

  def test_更新
    assert feed = feed_of(user)

    sign_in user
    patch feed_path(feed), params: { feed: feed_params }
    assert_response :redirect
  end

  def test_他人のフィードは編集できない
    sign_in user
    assert feed = Feed.where('user_id <> ?', user).first

    get edit_feed_path(feed)
    assert_response :not_found
  end

  def test_他人のフィードは更新できない
    sign_in user
    assert feed = Feed.where('user_id <> ?', user).first

    patch feed_path(feed), params: { feed: feed_params }
    assert_response :not_found
  end

  def test_他人のフィードは削除できない
    sign_in user
    assert feed = Feed.where('user_id <> ?', user).first

    assert_no_difference 'Feed.not_deleted.count' do
      delete feed_path(feed)
    end
    assert_response :not_found
  end

  def test_fetch_titleでfeedが解決できない場合はokを返す
    sign_in user
    fake_feed = Struct.new(:feed?) { def feed? = false }.new(false)

    with_feed_new(fake_feed) do
      get fetch_title_feeds_path, params: { feed_url: 'https://example.com/feed.xml' }
    end

    assert_response :ok
    assert_equal '', response.body
  end

  def test_show_renders_visited_class_on_visited_feed_item
    stub_feed_with_items([{ title: 'Article One', url: 'https://example.com/article-one' }])
    VisitedLink.where(user_id: user.id).delete_all
    VisitedLink.record!(user, 'https://example.com/article-one')
    sign_in user
    get feed_path(feed_of(user), format: :html), xhr: true
    assert_response :success
    assert_select 'a.link--visited[href=?]', 'https://example.com/article-one', count: 1
  end

  def test_show_does_not_render_visited_class_on_unvisited_feed_item
    stub_feed_with_items([{ title: 'Article One', url: 'https://example.com/article-one' }])
    VisitedLink.where(user_id: user.id).delete_all
    sign_in user
    get feed_path(feed_of(user), format: :html), xhr: true
    assert_response :success
    assert_select 'a.link--visited', count: 0
  end

  def test_show_issues_single_visited_links_query_regardless_of_item_count
    stub_feed_with_items([
      { title: 'A', url: 'https://example.com/a' },
      { title: 'B', url: 'https://example.com/b' },
      { title: 'C', url: 'https://example.com/c' }
    ])
    VisitedLink.where(user_id: user.id).delete_all
    sign_in user
    n = count_visited_link_queries { get feed_path(feed_of(user), format: :html), xhr: true }
    assert_equal 1, n, "Expected 1 visited_links query (N+1 guard), got #{n}"
  end

  def test_show_hides_entry_like_when_use_feed_article_histories_off
    stub_feed_with_items([{ title: 'Article One', url: 'https://example.com/article-one' }])
    user.preference.update!(use_feed_article_histories: false)
    sign_in user
    get feed_path(feed_of(user), format: :html), xhr: true

    assert_response :success
    assert_select '.gadget-entry .entry-like-btn', count: 0
  end

  def test_show_renders_entry_like_when_use_feed_article_histories_on
    stub_feed_with_items([{ title: 'Article One', url: 'https://example.com/article-one' }])
    user.preference.update!(use_feed_article_histories: true)
    sign_in user
    get feed_path(feed_of(user), format: :html), xhr: true

    assert_response :success
    assert_select '.gadget-entry .entry-like-btn', count: 1
  end

  def test_show_renders_settings_link_in_gadget_header
    feed = feed_of(user)
    stub_feed_with_items([{ title: 'Article One', url: 'https://example.com/article-one' }])
    sign_in user
    get feed_path(feed, format: :html), xhr: true

    assert_response :success
    assert_select 'a.feed-gadget-settings-link[data-dialog=?]', "feed-settings-dialog-#{feed.id}", text: '設定'
    assert_select "dialog#feed-settings-dialog-#{feed.id}.feed-settings-dialog", count: 1
    assert_select 'form.feed-settings-dialog__form[data-remote=true][data-feed-id=?][data-feed-url=?]',
                  feed.id.to_s, feed_path(feed), count: 1
  end

  def test_ダッシュボードからのAJAX更新はokを返す
    feed = feed_of(user)
    sign_in user
    patch feed_path(feed),
          params: { feed: feed_params, return_to: 'dashboard' },
          xhr: true

    assert_response :ok
  end

  def test_一覧から非表示にするとガジェットから消え一覧には残る
    feed = feed_of(user)
    sign_in user
    get feeds_path
    assert_select 'tr.feed-hidden', count: 0
    hide_path = css_select('td.feeds-action a').find { |a| a.text == '非表示にする' }['href']

    patch hide_path
    assert_redirected_to feeds_path
    assert feed.reload.hidden?
    assert_not feed.deleted?
    assert_equal 'slashdot.jp', feed.title
    assert_equal 'http://slashdot.jp/slashdotjp.rss', feed.feed_url

    follow_redirect!
    assert_select 'tr.feed-hidden', count: 1 do
      assert_select '.feed-title', text: feed.title
      assert_select '.feed-hidden-label', text: '非表示'
      assert_select 'a', text: '再表示する'
      assert_select 'a', text: '編集'
      assert_select 'a', text: '削除'
    end

    get root_path
    assert_response :success
    assert_select "#feed_#{feed.id}", count: 0
  end

  def test_一覧から再表示するとガジェットに戻る
    feed = feed_of(user)
    feed.update!(hidden: true)
    user.preference.update!(locale: 'en')
    sign_in user
    get feeds_path
    assert_select '.feed-hidden-label', text: 'Hidden'
    unhide_path = css_select('td.feeds-action a').find { |a| a.text == 'Show again' }['href']

    patch unhide_path
    assert_redirected_to feeds_path
    assert_not feed.reload.hidden?

    get root_path
    assert_select "#feed_#{feed.id}", count: 1
  end

  def test_非表示のフィードを編集しても非表示のまま
    feed = feed_of(user)
    feed.update!(hidden: true)
    sign_in user
    patch feed_path(feed), params: { feed: feed_params }

    assert_redirected_to feeds_path
    assert_equal 'Test Feed', feed.reload.title
    assert feed.hidden?
  end

  def test_他人のフィードは非表示にできない
    feed = Feed.where('user_id <> ?', user).first
    sign_in user
    patch feed_path(feed), params: { feed: { hidden: true } }

    assert_response :not_found
    assert_not feed.reload.hidden?
  end

  def test_通常の更新は一覧へリダイレクトする
    feed = feed_of(user)
    sign_in user
    patch feed_path(feed), params: { feed: feed_params }

    assert_redirected_to feeds_path
  end

  private

  def stub_feed_with_items(items)
    xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><rss version=\"2.0\"><channel><title>T</title><link>http://example.com</link><description>D</description>#{items.map { |i| "<item><title>#{i[:title]}</title><link>#{i[:url]}</link></item>" }.join}</channel></rss>"
    WebMock.stub_request(:get, 'http://slashdot.jp/slashdotjp.rss')
      .to_return(status: 200, body: xml, headers: { 'Content-Type' => 'application/rss+xml' })
  end

  def with_feed_new(fake_feed)
    singleton = Feed.singleton_class
    singleton.send(:alias_method, :__feeds_test_original_new, :new)
    singleton.send(:define_method, :new) { |*_args, &_block| fake_feed }
    yield
  ensure
    singleton.send(:alias_method, :new, :__feeds_test_original_new)
    singleton.send(:remove_method, :__feeds_test_original_new)
  end

end
