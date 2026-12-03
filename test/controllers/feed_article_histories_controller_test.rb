require 'test_helper'

class FeedArticleHistoriesControllerTest < ActionDispatch::IntegrationTest
  def setup
    @user = User.find(1)
    @other_user = User.find(2)
    @user.preference.update!(use_feed_article_histories: true)
    VisitedLink.delete_all
  end

  def test_index_success
    sign_in @user
    get feed_article_histories_path
    assert_response :success
    assert_select '#history-page.history-page', count: 1
  end

  def test_index_shows_feed_title
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/feed-a', title: 'Feed Headline', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'Feed Headline'
    assert_select 'ol.history-list li.history-entry', count: 1
  end

  def test_index_shows_gadget_label_for_feed
    sign_in @user
    feed = Feed.find(1)
    VisitedLink.record!(@user, 'https://example.com/feed-a', title: 'Feed Headline', source: 'feed',
                      gadget_id: feed.gadget_id)

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li .history-gadget-label', text: feed.title, count: 1
  end

  def test_index_shows_removed_fallback_for_missing_gadget
    sign_in @user
    VisitedLink.create!(
      user: @user,
      url: 'https://example.com/feed-a',
      title: 'Feed Headline',
      source: 'feed',
      gadget_id: 'feed_999999',
      visited_at: Time.current
    )

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li .history-gadget-label',
                  text: I18n.t('feed_article_histories.index.gadget_removed'), count: 1
  end

  def test_index_hides_gadget_label_when_gadget_id_nil
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/feed-a', title: 'Feed Headline', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li .history-gadget-label', count: 0
  end

  def test_index_excludes_url_only_rows
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/feed-a', title: 'Feed Headline', source: 'feed')
    VisitedLink.record!(@user, 'https://example.com/url-only')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'Feed Headline'
    assert_not_includes response.body, 'url-only'
  end

  def test_index_shows_mastodon_title
    sign_in @user
    VisitedLink.record!(@user, 'https://mastodon.example/@user/1', title: 'Mastodon Toot Headline', source: 'mastodon')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'Mastodon Toot Headline'
  end

  def test_index_shows_x_title
    sign_in @user
    VisitedLink.record!(@user, 'https://x.com/user/status/1', title: 'X Post Headline', source: 'x')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'X Post Headline'
  end

  def test_index_shows_feed_source_icon
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/feed-a', title: 'Feed Headline', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    label = I18n.t('feed_article_histories.index.sources.feed')
    assert_select 'ol li .history-source-icon[role=img][aria-label=?][title=?]', label, label, count: 1
    assert_select 'ol li .history-source-icon svg', count: 1
  end

  def test_index_shows_x_source_icon
    sign_in @user
    VisitedLink.record!(@user, 'https://x.com/user/status/1', title: 'X Post Headline', source: 'x')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    label = I18n.t('feed_article_histories.index.sources.x')
    assert_select 'ol li .history-source-icon[role=img][aria-label=?][title=?]', label, label, count: 1
    assert_select 'ol li .history-source-icon svg', count: 1
  end

  def test_index_shows_mastodon_source_icon
    sign_in @user
    VisitedLink.record!(@user, 'https://mastodon.example/@user/1', title: 'Mastodon Toot Headline', source: 'mastodon')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    label = I18n.t('feed_article_histories.index.sources.mastodon')
    assert_select 'ol li .history-source-icon[role=img][aria-label=?][title=?]', label, label, count: 1
    assert_select 'ol li .history-source-icon svg', count: 1
  end

  def test_index_shows_visited_at
    sign_in @user
    VisitedLink.create!(
      user: @user,
      url: 'https://example.com/visited-at-test',
      title: 'Visited At Article',
      source: 'feed',
      visited_at: Time.utc(2026, 9, 21, 13, 45)
    )
    link = VisitedLink.last

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li time.history-visited-at[datetime=?]', link.visited_at.iso8601
    assert_includes response.body, I18n.l(link.visited_at, format: :admin_datetime)
  end

  def test_index_orders_newest_first
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/older', title: 'Older Article', source: 'feed')

    travel 1.second do
      VisitedLink.record!(@user, 'https://example.com/newer', title: 'Newer Article', source: 'feed')
    end

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_operator response.body.index('Newer Article'), :<, response.body.index('Older Article')
  end

  def test_index_empty_state
    sign_in @user
    get feed_article_histories_path

    assert_response :success
    assert_select '.history-empty', text: I18n.t('feed_article_histories.index.empty_liked')
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
  end

  def test_index_all_filter_empty_message
    sign_in @user
    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select '.history-empty', text: I18n.t('feed_article_histories.index.empty')
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.all'), count: 1
  end

  def test_index_excludes_other_user_rows
    sign_in @user
    VisitedLink.record!(@other_user, 'https://example.com/other', title: 'Other User Article', source: 'feed')

    get feed_article_histories_path

    assert_response :success
    assert_not_includes response.body, 'Other User Article'
  end

  def test_index_liked_zero_excludes_other_user_unliked_rows
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/mine', title: 'My Article', source: 'feed')
    VisitedLink.record!(@other_user, 'https://example.com/other', title: 'Other User Article', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'My Article'
    assert_not_includes response.body, 'Other User Article'
  end

  def test_index_excludes_other_user_liked_rows
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/mine-liked', title: 'My Liked Article', source: 'feed')
    VisitedLink.find_by!(user_id: @user.id, url: 'https://example.com/mine-liked').update!(liked_at: Time.current)
    VisitedLink.record!(@other_user, 'https://example.com/other-liked', title: 'Other User Liked Article', source: 'feed')
    VisitedLink.find_by!(user_id: @other_user.id, url: 'https://example.com/other-liked').update!(liked_at: Time.current)

    get feed_article_histories_path

    assert_response :success
    assert_includes response.body, 'My Liked Article'
    assert_not_includes response.body, 'Other User Liked Article'

    get feed_article_histories_path(liked: 1)

    assert_response :success
    assert_includes response.body, 'My Liked Article'
    assert_not_includes response.body, 'Other User Liked Article'
  end

  def test_unauthenticated_redirects_to_sign_in
    get feed_article_histories_path

    assert_response :redirect
    assert_redirected_to new_user_session_path
  end

  def test_index_returns_not_found_when_use_feed_article_histories_off
    sign_in @user
    @user.preference.update!(use_feed_article_histories: false)

    get feed_article_histories_path

    assert_response :not_found
  end

  def test_index_link_has_target_blank_when_open_in_new_tab
    sign_in @user
    @user.preference.update!(open_links_in_new_tab: true)
    VisitedLink.record!(@user, 'https://example.com/article', title: 'Article', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li a[href=?][target=?][rel=?]', 'https://example.com/article', '_blank', 'noopener noreferrer', text: 'Article'
  end

  def test_index_link_has_no_target_when_open_in_new_tab_off
    sign_in @user
    @user.preference.update!(open_links_in_new_tab: false)
    VisitedLink.record!(@user, 'https://example.com/article', title: 'Article', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li a[href=?]', 'https://example.com/article', text: 'Article'
    assert_select 'ol li a[href=?][target=?]', 'https://example.com/article', '_blank', count: 0
  end

  def test_index_paginates_first_page
    sign_in @user
    seed_history(Kaminari.config.default_per_page + 1)

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li a', text: "History Item #{Kaminari.config.default_per_page}", count: 1
    assert_select 'ol li a', text: 'History Item 0', count: 0
    assert_select '.history-pagination--top nav.pagination', count: 1
    assert_select '.history-pagination--bottom nav.pagination', count: 1
    assert_history_page_query(rel: 'next', liked: '0', page: '2')
  end

  def test_index_paginates_second_page
    sign_in @user
    seed_history(Kaminari.config.default_per_page + 1)

    get feed_article_histories_path(liked: 0, page: 2)

    assert_response :success
    assert_select 'ol li a', text: 'History Item 0', count: 1
    assert_select 'ol li a', text: "History Item #{Kaminari.config.default_per_page}", count: 0
    assert_select '.history-pagination--top nav.pagination', count: 1
    assert_select '.history-pagination--bottom nav.pagination', count: 1
    assert_history_page_query(rel: 'prev', liked: '0', page: nil)
  end

  def test_index_shows_like_filter_links
    sign_in @user
    get feed_article_histories_path

    assert_response :success
    assert_select 'a.history-filter-link[href=?]', feed_article_histories_path(liked: 0),
                  text: I18n.t('feed_article_histories.index.filter.all')
    assert_select 'a.history-filter-link[href=?]', feed_article_histories_path(liked: 1),
                  text: I18n.t('feed_article_histories.index.filter.liked')
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
    assert_select 'a.history-filter-link--active',
                  text: I18n.t('feed_article_histories.index.filter.all'), count: 0
  end

  def test_index_liked_filter_excludes_unliked_rows
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/liked', title: 'Liked Article', source: 'feed')
    VisitedLink.find_by!(user_id: @user.id, url: 'https://example.com/liked').update!(liked_at: Time.current)
    VisitedLink.record!(@user, 'https://example.com/plain', title: 'Plain Article', source: 'feed')

    get feed_article_histories_path(liked: 1)

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_not_includes response.body, 'Plain Article'
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
  end

  def test_index_liked_filter_empty_message
    sign_in @user
    get feed_article_histories_path(liked: 1)

    assert_response :success
    assert_includes response.body, I18n.t('feed_article_histories.index.empty_liked')
    assert_select "a.history-filter-link--active[aria-current=page]", text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
  end

  def test_index_shows_entry_like_button
    sign_in @user
    VisitedLink.record!(@user, 'https://example.com/article', title: 'Article', source: 'feed')

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li.history-entry .entry-like-btn', count: 1
  end

  def test_index_hides_pagination_when_one_page
    sign_in @user
    seed_history(Kaminari.config.default_per_page)

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_select 'ol li a', count: Kaminari.config.default_per_page
    assert_select 'nav.pagination', count: 0
  end

  def test_index_without_params_hides_unliked_rows
    sign_in @user
    record_liked_and_plain

    get feed_article_histories_path

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_not_includes response.body, 'Plain Article'
  end

  def test_index_liked_zero_includes_unliked_rows
    sign_in @user
    record_liked_and_plain

    get feed_article_histories_path(liked: 0)

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_includes response.body, 'Plain Article'
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.all'), count: 1
  end

  def test_index_boolean_true_hides_unliked_rows
    sign_in @user
    record_liked_and_plain

    get feed_article_histories_path(liked: true)

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_not_includes response.body, 'Plain Article'
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
  end

  def test_index_empty_liked_param_hides_unliked_rows
    sign_in @user
    record_liked_and_plain

    get feed_article_histories_path, params: { liked: '' }

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_not_includes response.body, 'Plain Article'
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.liked'), count: 1
    assert_select 'a.history-filter-link--active',
                  text: I18n.t('feed_article_histories.index.filter.all'), count: 0
  end

  def test_index_boolean_false_includes_unliked_rows
    sign_in @user
    record_liked_and_plain

    get feed_article_histories_path(liked: 'false')

    assert_response :success
    assert_includes response.body, 'Liked Article'
    assert_includes response.body, 'Plain Article'
    assert_select 'a.history-filter-link--active[aria-current=page]',
                  text: I18n.t('feed_article_histories.index.filter.all'), count: 1
  end

  def test_index_pagination_preserves_liked_filter
    sign_in @user
    per_page = Kaminari.config.default_per_page
    seed_history(per_page + 1, liked: true)
    VisitedLink.create!(
      user: @user,
      url: 'https://example.com/plain',
      title: 'Plain Article',
      source: 'feed',
      visited_at: Time.utc(2026, 9, 22)
    )

    get feed_article_histories_path

    assert_response :success
    assert_select 'ol li a', text: "History Item #{per_page}", count: 1
    assert_select 'ol li a', text: 'History Item 0', count: 0
    assert_not_includes response.body, 'Plain Article'
    assert_history_page_query(rel: 'next', liked: '1', page: '2')

    get feed_article_histories_path(liked: 1)

    assert_response :success
    assert_history_page_query(rel: 'next', liked: '1', page: '2')

    get feed_article_histories_path(page: 2)

    assert_response :success
    assert_select 'ol li a', text: 'History Item 0', count: 1
    assert_select 'ol li a', text: 'History Item 1', count: 0
    assert_not_includes response.body, 'Plain Article'
    assert_history_page_query(rel: 'prev', liked: '1', page: nil)
  end

  private

  def record_liked_and_plain
    VisitedLink.record!(@user, 'https://example.com/liked', title: 'Liked Article', source: 'feed')
    VisitedLink.find_by!(user_id: @user.id, url: 'https://example.com/liked').update!(liked_at: Time.current)
    VisitedLink.record!(@user, 'https://example.com/plain', title: 'Plain Article', source: 'feed')
  end

  def seed_history(count, liked: false)
    count.times do |i|
      attrs = {
        user: @user,
        url: "https://example.com/hist-#{i}",
        title: "History Item #{i}",
        source: 'feed',
        visited_at: Time.utc(2026, 9, 21, 0, 0, i)
      }
      attrs[:liked_at] = Time.utc(2026, 9, 21, 0, 0, i) if liked
      VisitedLink.create!(attrs)
    end
  end

  def assert_history_page_query(rel:, liked:, page:)
    ['.history-pagination--top', '.history-pagination--bottom'].each do |region|
      assert_select "#{region} a[rel=#{rel}]" do |elements|
        query = Rack::Utils.parse_query(URI.parse(elements.first['href']).query.to_s)
        assert_equal liked, query['liked'], elements.first['href']
        if page.nil?
          assert_nil query['page'], elements.first['href']
        else
          assert_equal page, query['page'], elements.first['href']
        end
      end
    end
  end
end
