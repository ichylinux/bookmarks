module FeedGadgetHeaderHelpers
  # feeds/show.html.erb がヘッダに描画するサイト名リンク。
  # common/_gadget_title_with_icon.html.erb 経由で .gadget-title-drag-handle の
  # 内側に入るため、並べ替えドラッグとクリックが競合しやすい箇所。
  # 定数ではなくメソッドで公開する（ステップ定義ブロックからの定数参照は
  # レキシカルスコープの都合で解決できないため）。
  def feed_header_link_selector
    '.gadget[id^="feed_"] .gadget-title-text a'
  end

  def feed_header_link_probe_js
    <<~JS
      window.__feedHeaderLinkClicked = false;
      window.__gadgetSortStarted = false;
      jQuery('.gadgets').on('sortstart', function() { window.__gadgetSortStarted = true; });
      document.querySelector(#{feed_header_link_selector.to_json})
        .addEventListener('click', function(e) {
          window.__feedHeaderLinkClicked = true;
          // 外部サイトへ実際に遷移させない（WebMock はブラウザの遷移を止められない）
          e.preventDefault();
        }, true);
    JS
  end
end

World(FeedGadgetHeaderHelpers)

もし /^フィードガジェットのヘッダにサイト名 "([^"]*)" が表示される$/ do |name|
  link = find(feed_header_link_selector, text: name, wait: 15)
  assert link[:href].present?, "ヘッダのサイト名 #{name.inspect} が href を持っていません"
  capture
end

もし /^フィードガジェットのヘッダのサイト名のナビゲーションを抑制します。$/ do
  page.execute_script(feed_header_link_probe_js)
  capture
end

# 押してから離すまでにポインタが数 px 動く「普通のクリック」を再現する。
# ぴたりと止まったクリックでは sortable のドラッグ（distance 既定値 1px）が
# 始まらないため、この不具合は再現できない。
# 移動量は 5px 未満にすること: 5px 以上動かすと Chrome がリンクのネイティブ
# ドラッグを開始し、ガジェット外の普通のリンクでも click が出なくなるため、
# 本件とは無関係の理由で失敗してしまう。
もし /^フィードガジェットのヘッダのサイト名を、ポインタを数ピクセル動かしながらクリックします。$/ do
  link = find(feed_header_link_selector)

  Capybara.current_session.driver.browser.action
          .move_to(link.native)
          .click_and_hold
          .move_by(3, 2)
          .release
          .perform
  capture
end

ならば /^そのサイト名リンクのクリックが発火しています。$/ do
  assert wait_until { page.evaluate_script('window.__feedHeaderLinkClicked === true') },
         'ヘッダのサイト名のクリックがガジェット並べ替えドラッグに吸われています'
  capture
end

ならば /^ガジェットの並べ替えドラッグは開始されていません。$/ do
  assert !page.evaluate_script('window.__gadgetSortStarted === true'),
         'ヘッダのサイト名を押しただけでガジェットの並べ替えドラッグが始まっています'
  capture
end

もし /^ガジェット並べ替えの監視を開始します。$/ do
  page.execute_script(feed_header_link_probe_js)
  capture
end

# ハンドル全体の中心はタイトルテキスト（サイト名リンク）に重なるため、
# リンクではないアイコン側を掴む。アイコン上での押下は sortable に届く
# 必要がある（gadget_header_settings.js のヘッダガードが握り潰していないことの検証）。
もし /^フィードガジェットのドラッグハンドルのアイコンを数ピクセルドラッグします。$/ do
  icon = find('.gadget[id^="feed_"] .gadget-title-drag-handle .gadget-title-icon')

  Capybara.current_session.driver.browser.action
          .move_to(icon.native)
          .click_and_hold
          .move_by(3, 2)
          .release
          .perform
  capture
end

ならば /^ガジェットの並べ替えドラッグが開始されています。$/ do
  assert wait_until { page.evaluate_script('window.__gadgetSortStarted === true') },
         'ドラッグハンドルのアイコンを押してもガジェットの並べ替えドラッグが始まりません'
  capture
end

もし /^フィードガジェットが表示されたモバイル版ルートページを開きます。$/ do
  sign_in user
  ensure_mobile_viewport!
  visit root_path
  navigate_to_gadget_column!(feed_gadget_id_prefix)
  assert has_selector?('.gadget[id^="feed_"]', visible: true)
  find(feed_header_link_selector, wait: 15)
  capture
end

もし /^フィードガジェットのヘッダをタップして操作を表示します。$/ do
  ensure_gadget_header_actions_visible!(gadget_id_prefix: feed_gadget_id_prefix, gadget_icon: 'feed')
  capture
end

もし /^フィード設定リンクをタップしてダイアログを開きます。$/ do
  open_gadget_settings_dialog!(
    gadget_id_prefix: feed_gadget_id_prefix,
    settings_link_class: 'feed-gadget-settings-link',
    gadget_icon: 'feed'
  )
  capture
end

もし /^フィードガジェット設定でタイトルを "([^"]*)" に変更して保存すると、ヘッダのタイトルが即座に変わります。$/ do |title|
  dialog_id = find('dialog.feed-settings-dialog[open]', visible: :all)[:id]
  feed = Feed.find(dialog_id.delete_prefix('feed-settings-dialog-'))
  gadget_sel = "##{feed.gadget_id}"

  # 保存後の再読込（feeds#show）はリモート RSS の取得を待つため遅い。その応答を
  # 保留させ、再読込の完了を待たずにヘッダへ反映されることを確かめる。
  page.execute_script(<<~JS, "/feeds/#{feed.id}")
    const reloadPath = arguments[0];
    const originalGet = jQuery.get;
    jQuery.get = function(url) {
      if (url === reloadPath) return jQuery.Deferred().promise();
      return originalGet.apply(this, arguments);
    };
  JS

  within 'dialog.feed-settings-dialog[open]' do
    find('input[name="feed[title]"]').set(title)
    find('.feed-settings-dialog__submit').click
  end
  assert wait_until { !has_selector?('dialog.feed-settings-dialog[open]', visible: :all, wait: 0.5) },
         '設定ダイアログが閉じません'
  assert wait_until { feed.reload.title == title }, 'タイトルが保存されていません'

  assert_selector("#{gadget_sel} .gadget-title-text a", exact_text: title, wait: 5)
  capture
end

もし /^フィード管理画面を開きます。$/ do
  visit feeds_path
  assert has_selector?('table.feeds')
  capture
end

もし /^フィード一覧の "([^"]*)" をクリックします。$/ do |action|
  within('table.feeds') { click_link(action, exact: true) }
  # 切り替え後は逆の操作が表示される。反映を待ってから次へ進む
  assert has_no_link?(action, exact: true), "#{action.inspect} をクリックしても表示が切り替わりません"
  capture
end

ならば /^フィードは非表示として一覧に残っています。$/ do
  assert has_selector?('table.feeds tr.feed-hidden .feed-hidden-label', exact_text: '非表示', count: 1)
  capture
end

ならば /^ルートページにフィードガジェットは表示されません。$/ do
  visit root_path
  assert has_selector?('.gadget')
  assert has_no_selector?('.gadget[id^="feed_"]', visible: :all)
  capture
end

ならば /^ルートページにフィードガジェットが表示されます。$/ do
  visit root_path
  assert has_selector?('.gadget[id^="feed_"]', count: 1)
  capture
end
