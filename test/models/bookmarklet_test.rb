require 'test_helper'

class BookmarkletTest < ActiveSupport::TestCase
  def setup
    @user = users(:one)
    Bookmarklet.delete_all
  end

  def test_register_creates_row
    assert_difference -> { Bookmarklet.count }, 1 do
      Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Article A')
    end

    row = Bookmarklet.find_by!(user_id: @user.id, url: 'https://example.com/a')
    assert_equal 'Article A', row.title
  end

  def test_register_does_not_create_visited_link
    assert_no_difference -> { VisitedLink.count } do
      Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Article A')
    end
  end

  def test_register_upserts_same_url
    Bookmarklet.register!(@user, url: 'https://example.com/a#frag', title: 'First')

    assert_no_difference -> { Bookmarklet.count } do
      Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Updated')
    end

    row = Bookmarklet.find_by!(user_id: @user.id, url: 'https://example.com/a')
    assert_equal 'Updated', row.title
  end

  def test_register_clears_done_on_reregister
    row = Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'First')
    row.update!(done: true)

    Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Again')
    row.reload
    assert_not row.done?
    assert_equal 'Again', row.title
  end

  def test_register_restores_soft_deleted_row
    row = Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Old')
    row.update!(done: true)
    row.destroy_logically!

    assert_no_difference -> { Bookmarklet.count } do
      restored = Bookmarklet.register!(@user, url: 'https://example.com/a', title: 'Again')
      assert_equal row.id, restored.id
    end

    row.reload
    assert_not row.deleted?
    assert_not row.done?
    assert_equal 'Again', row.title
  end

  def test_register_defaults_title_to_url
    row = Bookmarklet.register!(@user, url: 'https://example.com/untitled')
    assert_equal 'https://example.com/untitled', row.title
  end

  def test_register_rejects_blank_url
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: '  ', title: 'Nope')
    end
  end

  def test_register_rejects_title_over_gadget_title_limit
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: 'https://example.com/long-title', title: 'あ' * 300)
    end
  end

  def test_register_rejects_default_title_from_long_url
    long_path = 'a' * 300
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: "https://example.com/?q=#{long_path}", title: '')
    end
  end

  def test_register_upserts_when_url_index_prefix_collides
    base = "https://example.com/?q=#{'a' * 800}"
    first = Bookmarklet.register!(@user, url: "#{base}1", title: 'First')
    second = Bookmarklet.register!(@user, url: "#{base}2", title: 'Second')

    assert_no_difference -> { Bookmarklet.count } do
      assert_equal first.id, second.id
    end
    assert_equal 'Second', second.title
  end

  def test_register_handles_record_not_unique_race
    url = 'https://example.com/race'
    row = Bookmarklet.create!(user_id: @user.id, url: url, title: 'Seed')

    lookups = 0
    original = Bookmarklet.method(:find_by_url_key)
    Bookmarklet.define_singleton_method(:find_by_url_key) do |user_id, normalized|
      lookups += 1
      return nil if lookups == 1

      original.call(user_id, normalized)
    end
    begin
      updated = Bookmarklet.register!(@user, url: url, title: 'After race')
      assert_equal row.id, updated.id
      assert_equal 'After race', updated.title
    ensure
      Bookmarklet.define_singleton_method(:find_by_url_key, original)
    end
  end

  def test_register_rejects_javascript_url
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: 'javascript:alert(1)', title: 'XSS')
    end
  end

  def test_register_rejects_data_url
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: 'data:text/html,<script>alert(1)</script>', title: 'Data')
    end
  end

  def test_register_rejects_ftp_url
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: 'ftp://example.com/file', title: 'FTP')
    end
  end
end
