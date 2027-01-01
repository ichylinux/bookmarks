require 'test_helper'

class MastodonAccountsControllerTest < ActionDispatch::IntegrationTest
  def test_一覧
    sign_in user
    get mastodon_accounts_path
    assert_response :success
    assert_equal '/mastodon_accounts', path
  end

  def test_一覧が日本語ロケールでUIを表示する
    account = mastodon_account_of(user.id)
    user.preference.update!(locale: 'ja')
    sign_in user
    get mastodon_accounts_path

    assert_response :success
    assert_select 'html[lang=?]', 'ja'
    assert_select '.actions a', text: '追加', count: 1
    assert_select 'th', text: 'プロフィールURL'
    assert_select 'th', text: '表示件数'
    assert_select 'th', text: '操作'
    assert_select 'div.profile_url', text: account.profile_url
    assert_select 'a', text: '編集'
    assert_select 'a', text: '削除'
  end

  def test_一覧が英語ロケールでUIを表示する
    account = mastodon_account_of(user.id)
    user.preference.update!(locale: 'en')
    sign_in user
    get mastodon_accounts_path

    assert_response :success
    assert_select 'html[lang=?]', 'en'
    assert_select '.actions a', text: 'Add', count: 1
    assert_select 'th', text: 'Profile URL'
    assert_select 'th', text: 'Display count'
    assert_select 'th', text: 'Actions'
    assert_select 'div.profile_url', text: account.profile_url
    assert_select 'a', text: 'Edit'
    assert_select 'a', text: 'Delete'
  end

  def test_空の一覧が英語ロケールで翻訳される
    MastodonAccount.where(user_id: user.id).delete_all
    user.preference.update!(locale: 'en')
    sign_in user
    get mastodon_accounts_path

    assert_response :success
    assert_select 'div', text: 'No Mastodon accounts have been added.'
  end

  def test_他人のアカウントは編集できない
    sign_in user
    other = mastodon_accounts(:two)

    get edit_mastodon_account_path(other)
    assert_response :not_found
  end

  def test_追加して一覧に表示される
    MastodonAccount.where(user_id: user.id).delete_all
    sign_in user
    assert_difference -> { MastodonAccount.where(user_id: user.id).not_deleted.count }, 1 do
      post mastodon_accounts_path, params: { mastodon_account: mastodon_account_params }
    end
    assert_redirected_to mastodon_accounts_path
    follow_redirect!
    assert_response :success
    assert_select 'div.profile_url', text: 'https://ruby.social/@TestUser'
  end

  def test_編集で表示件数を更新できる
    account = mastodon_account_of(user.id)
    sign_in user
    patch mastodon_account_path(account), params: {
      mastodon_account: { profile_url: account.profile_url, display_count: 10 }
    }
    assert_redirected_to mastodon_accounts_path
    assert_equal 10, account.reload.display_count
  end

  def test_一覧から非表示にするとガジェットから消え一覧には残る
    account = mastodon_account_of(user.id)
    sign_in user
    get mastodon_accounts_path
    assert_select 'tr.mastodon-account-hidden', count: 0
    hide_path = css_select('table.mastodon_accounts a').find { |a| a.text == '非表示にする' }['href']

    patch hide_path
    assert_redirected_to mastodon_accounts_path
    assert account.reload.hidden?
    assert_not account.deleted?
    assert_equal 'https://ruby.social/@FastRuby', account.profile_url
    assert_equal 5, account.display_count

    follow_redirect!
    assert_select 'tr.mastodon-account-hidden', count: 1 do
      assert_select 'div.profile_url', text: account.profile_url
      assert_select '.mastodon-account-hidden-label', text: '非表示'
      assert_select 'a', text: '再表示する'
      assert_select 'a', text: '編集'
      assert_select 'a', text: '削除'
    end

    get root_path
    assert_response :success
    assert_select "##{account.gadget_id}", count: 0
  end

  def test_一覧から再表示するとガジェットに戻る
    account = mastodon_account_of(user.id)
    account.update!(hidden: true)
    user.preference.update!(locale: 'en')
    sign_in user
    get mastodon_accounts_path
    assert_select '.mastodon-account-hidden-label', text: 'Hidden'
    unhide_path = css_select('table.mastodon_accounts a').find { |a| a.text == 'Show again' }['href']

    patch unhide_path
    assert_redirected_to mastodon_accounts_path
    assert_not account.reload.hidden?
    follow_redirect!
    assert_select 'table.mastodon_accounts a', text: 'Hide', count: 1

    get root_path
    assert_select "##{account.gadget_id}", count: 1
  end

  def test_非表示のアカウントを編集しても非表示のまま
    account = mastodon_account_of(user.id)
    account.update!(hidden: true)
    sign_in user
    patch mastodon_account_path(account), params: { mastodon_account: mastodon_account_params }

    assert_redirected_to mastodon_accounts_path
    assert_equal 7, account.reload.display_count
    assert account.hidden?
  end

  def test_他人のアカウントは非表示にできない
    other = mastodon_accounts(:two)
    sign_in user
    patch mastodon_account_path(other), params: { mastodon_account: { hidden: true } }

    assert_response :not_found
    assert_not other.reload.hidden?
  end

  def test_削除でソフトデリートされる
    account = mastodon_account_of(user.id)
    sign_in user
    assert_difference -> { MastodonAccount.where(user_id: user.id).not_deleted.count }, -1 do
      delete mastodon_account_path(account)
    end
    assert_redirected_to mastodon_accounts_path
    assert account.reload.deleted
  end

  def test_show_renders_preview_links
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [{ content: '<p>Preview line</p>', url: 'https://ruby.social/@x/1' }])
    sign_in user
    get mastodon_account_path(account, format: :html)

    assert_response :success
    assert_select 'a[href=?]', 'https://ruby.social/@x/1', text: 'Preview line'
  end

  def test_show_renders_error_message_on_timeout
    account = mastodon_account_of(user.id)
    WebMock.stub_request(:get, /ruby\.social\/api\/v1\/accounts\/lookup/).to_timeout
    user.preference.update!(locale: 'en')
    sign_in user
    get mastodon_account_path(account, format: :html)

    assert_response :success
    assert_select 'span', text: 'The Mastodon server took too long to respond.'
  end

  def test_show_renders_settings_link_in_gadget_header
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [{ content: '<p>Line</p>', url: 'https://ruby.social/@x/1' }])
    sign_in user
    get mastodon_account_path(account, format: :html), xhr: true

    assert_response :success
    assert_select 'a.mastodon-gadget-settings-link[data-dialog=?]',
                  "mastodon-settings-dialog-#{account.id}", text: '設定'
    assert_select "dialog#mastodon-settings-dialog-#{account.id}.feed-settings-dialog", count: 1
    assert_select 'form.gadget-settings-dialog__form[data-remote=true][data-gadget-id=?][data-gadget-url=?]',
                  account.id.to_s, mastodon_account_path(account), count: 1
  end

  def test_ダッシュボードからのAJAX更新はokを返す
    account = mastodon_account_of(user.id)
    sign_in user
    patch mastodon_account_path(account),
          params: {
            mastodon_account: { profile_url: account.profile_url, display_count: 10 },
            return_to: 'dashboard'
          },
          xhr: true

    assert_response :ok
    assert_equal 10, account.reload.display_count
  end

  def test_ダッシュボードからのAJAX更新が不正なプロフィールURLでは422を返す
    account = mastodon_account_of(user.id)
    sign_in user
    patch mastodon_account_path(account),
          params: {
            mastodon_account: { profile_url: 'not-a-valid-profile-url', display_count: 5 },
            return_to: 'dashboard'
          },
          xhr: true

    assert_response :unprocessable_entity
    assert_match(/インスタンス/, response.body)
  end

  def test_show_xhr_returns_fragment_without_html_wrapper
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [{ content: '<p>XHR line</p>', url: 'https://ruby.social/@x/2' }])
    sign_in user
    get mastodon_account_path(account, format: :html), xhr: true

    assert_response :success
    refute_match(%r{<html}i, @response.body)
    assert_select 'a', text: 'XHR line'
  end

  def test_show_他人のアカウントは参照できない
    sign_in user
    other = mastodon_accounts(:two)

    get mastodon_account_path(other, format: :html)
    assert_response :not_found
  end

  def test_show_renders_visited_class_on_visited_toot
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [{ content: '<p>Toot one</p>', url: 'https://ruby.social/@x/100' }])
    VisitedLink.where(user_id: user.id).delete_all
    VisitedLink.record!(user, 'https://ruby.social/@x/100')
    sign_in user
    get mastodon_account_path(account, format: :html)
    assert_response :success
    assert_select 'a.link--visited[href=?]', 'https://ruby.social/@x/100', count: 1
  end

  def test_show_does_not_render_visited_class_on_unvisited_toot
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [{ content: '<p>Toot one</p>', url: 'https://ruby.social/@x/100' }])
    VisitedLink.where(user_id: user.id).delete_all
    sign_in user
    get mastodon_account_path(account, format: :html)
    assert_response :success
    assert_select 'a.link--visited', count: 0
  end

  def test_show_issues_single_visited_links_query_for_multiple_toots
    account = mastodon_account_of(user.id)
    stub_mastodon_success('ruby.social', 'FastRuby', [
      { content: '<p>T1</p>', url: 'https://ruby.social/@x/1' },
      { content: '<p>T2</p>', url: 'https://ruby.social/@x/2' },
      { content: '<p>T3</p>', url: 'https://ruby.social/@x/3' }
    ])
    VisitedLink.where(user_id: user.id).delete_all
    sign_in user
    n = count_visited_link_queries { get mastodon_account_path(account, format: :html) }
    assert_equal 1, n, "Expected 1 visited_links query (N+1 guard), got #{n}"
  end

  private

  def stub_mastodon_success(instance, username, statuses)
    WebMock.stub_request(:get, /#{Regexp.escape(instance)}\/api\/v1\/accounts\/lookup/)
      .to_return(
        status: 200,
        body: { id: 99, username: username }.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )
    WebMock.stub_request(:get, /#{Regexp.escape(instance)}\/api\/v1\/accounts\/99\/statuses/)
      .to_return(
        status: 200,
        body: statuses.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )
  end
end
