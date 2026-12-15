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

  def test_register_defaults_title_to_url
    row = Bookmarklet.register!(@user, url: 'https://example.com/untitled')
    assert_equal 'https://example.com/untitled', row.title
  end

  def test_register_rejects_blank_url
    assert_raises(ActiveRecord::RecordInvalid) do
      Bookmarklet.register!(@user, url: '  ', title: 'Nope')
    end
  end
end
