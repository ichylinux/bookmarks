require 'test_helper'

class BookmarkletsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def setup
    @user = users(:one)
    @user.preference.update!(use_bookmarklet: true)
    Bookmarklet.where(user_id: @user.id).delete_all
    VisitedLink.where(user_id: @user.id).delete_all
    sign_in @user
  end

  def test_create_registers_bookmarklet_without_visited_link
    assert_difference -> { Bookmarklet.count }, 1 do
      assert_no_difference -> { VisitedLink.count } do
        post bookmarklets_path, params: {
          return_to: 'dashboard',
          bookmarklet: { url: 'https://example.com/saved', title: 'Saved' }
        }, xhr: true
      end
    end

    assert_response :ok
    row = Bookmarklet.find_by!(user_id: @user.id, url: 'https://example.com/saved')
    assert_equal 'Saved', row.title
  end

  def test_create_upserts_existing_url
    Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Old')

    assert_no_difference -> { Bookmarklet.count } do
      post bookmarklets_path, params: {
        return_to: 'dashboard',
        bookmarklet: { url: 'https://example.com/saved', title: 'New' }
      }, xhr: true
    end

    assert_response :ok
    assert_equal 'New', Bookmarklet.find_by!(user_id: @user.id, url: 'https://example.com/saved').title
  end

  def test_create_requires_authentication
    sign_out @user
    post bookmarklets_path, params: { bookmarklet: { url: 'https://example.com/x', title: 'X' } }
    assert_redirected_to new_user_session_path
  end

  def test_create_returns_not_found_when_use_bookmarklet_off
    @user.preference.update!(use_bookmarklet: false)
    post bookmarklets_path, params: {
      return_to: 'dashboard',
      bookmarklet: { url: 'https://example.com/saved', title: 'Saved' }
    }, xhr: true
    assert_response :not_found
  end

  def test_index_lists_unread_bookmarklets_by_default
    Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Saved Article')
    read = Bookmarklet.register!(@user, url: 'https://example.com/read', title: 'Read Article')
    read.update!(done: true)

    get bookmarklets_path
    assert_response :success
    assert_select 'a[href=?]', 'https://example.com/saved', text: 'Saved Article'
    assert_select 'a[href=?]', 'https://example.com/read', count: 0
    assert_select 'a', text: I18n.t('actions.delete')
  end

  def test_index_filter_done
    Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Unread')
    read = Bookmarklet.register!(@user, url: 'https://example.com/read', title: 'Read Item')
    read.update!(done: true)

    get bookmarklets_path, params: { filter: 'done' }
    assert_response :success
    assert_select 'a[href=?]', 'https://example.com/read', text: 'Read Item'
    assert_select 'a[href=?]', 'https://example.com/saved', count: 0
  end

  def test_toggle_done_toggles_read_state
    row = Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Saved')
    assert_not row.done?

    patch toggle_done_bookmarklet_path(row), xhr: true
    assert_response :success
    assert_equal({ 'done' => true }, JSON.parse(@response.body))
    assert row.reload.done?

    patch toggle_done_bookmarklet_path(row), xhr: true
    assert_equal({ 'done' => false }, JSON.parse(@response.body))
    assert_not row.reload.done?
  end

  def test_index_returns_not_found_when_use_bookmarklet_off
    @user.preference.update!(use_bookmarklet: false)
    get bookmarklets_path
    assert_response :not_found
  end

  def test_destroy_soft_deletes_bookmarklet
    row = Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Saved')
    assert_no_difference -> { Bookmarklet.count } do
      assert_difference -> { Bookmarklet.not_deleted.count }, -1 do
        delete bookmarklet_path(row)
      end
    end
    assert_redirected_to bookmarklets_path
    assert row.reload.deleted?
    assert_nil Bookmarklet.not_deleted.find_by(id: row.id)
  end

  def test_destroy_xhr_returns_ok
    row = Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Saved')
    assert_no_difference -> { Bookmarklet.count } do
      delete bookmarklet_path(row), xhr: true
    end
    assert_response :ok
    assert row.reload.deleted?
  end

  def test_destroy_returns_not_found_for_other_user
    other = users(:two)
    row = Bookmarklet.register!(other, url: 'https://example.com/other', title: 'Other')
    delete bookmarklet_path(row)
    assert_response :not_found
    assert Bookmarklet.exists?(row.id)
  end

  def test_gadget_renders_unread_links_only
    Bookmarklet.register!(@user, url: 'https://example.com/saved', title: 'Saved Article')
    read = Bookmarklet.register!(@user, url: 'https://example.com/read', title: 'Read Article')
    read.update!(done: true)

    get gadget_bookmarklets_path
    assert_response :success
    assert_select '#bookmarklet_gadget'
    assert_select 'a[href=?]', 'https://example.com/saved', text: 'Saved Article'
    assert_select 'a[href=?]', 'https://example.com/read', count: 0
    assert_select 'button.bookmarklet-mark-read-btn', text: I18n.t('bookmarklets.actions.mark_read')
  end

  def test_gadget_returns_not_found_when_use_bookmarklet_off
    @user.preference.update!(use_bookmarklet: false)
    get gadget_bookmarklets_path
    assert_response :not_found
  end

  def test_create_xhr_rejects_title_over_255_characters
    post bookmarklets_path, params: {
      return_to: 'dashboard',
      bookmarklet: { url: 'https://example.com/long', title: 'あ' * 300 }
    }, xhr: true

    assert_response :unprocessable_entity
    assert_nil Bookmarklet.find_by(user_id: @user.id, url: 'https://example.com/long')
  end

  def test_create_xhr_rejects_javascript_url
    post bookmarklets_path, params: {
      return_to: 'dashboard',
      bookmarklet: { url: 'javascript:alert(1)', title: 'Bad' }
    }, xhr: true

    assert_response :unprocessable_entity
    assert_nil Bookmarklet.find_by(user_id: @user.id, url: 'javascript:alert(1)')
  end
end
