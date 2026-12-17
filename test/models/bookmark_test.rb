require 'test_helper'

class BookmarkTest < ActiveSupport::TestCase
  def test_parent_must_be_a_folder_owned_by_the_same_user
    owner = users(:one)
    other = users(:two)
    folder = Bookmark.create!(user_id: other.id, title: 'Other folder', url: nil)

    bookmark = Bookmark.new(
      user_id: owner.id,
      title: 'Mine',
      url: 'https://example.com/mine',
      parent_id: folder.id
    )

    assert_not bookmark.valid?
    assert bookmark.errors[:parent_id].present?
  end

  def test_url_rejects_a_protocol_relative_value
    bookmark = Bookmark.new(
      user_id: users(:one).id,
      title: 'Phish',
      url: '//evil.example/phish'
    )

    assert_not bookmark.valid?
    assert bookmark.errors[:url].present?
  end

  def test_url_rejects_a_non_http_scheme
    bookmark = Bookmark.new(
      user_id: users(:one).id,
      title: 'Script',
      url: 'javascript:alert(1)'
    )

    assert_not bookmark.valid?
    assert bookmark.errors[:url].present?
  end

  def test_url_accepts_japanese_characters
    bookmark = Bookmark.new(user_id: users(:one).id, title: '日本', url: 'https://ja.wikipedia.org/wiki/日本')

    assert bookmark.valid?, bookmark.errors.full_messages.inspect
  end

  def test_url_accepts_an_internationalized_host
    bookmark = Bookmark.new(user_id: users(:one).id, title: 'IDN', url: 'https://日本.jp/a b')

    assert bookmark.valid?, bookmark.errors.full_messages.inspect
  end

  def test_url_rejects_javascript_hidden_behind_control_characters
    ["java\tscript:alert(1)", "\u0001javascript:alert(1)", "javascript:alert('日本')"].each do |url|
      bookmark = Bookmark.new(user_id: users(:one).id, title: 'x', url: url)

      assert_not bookmark.valid?, url.inspect
      assert bookmark.errors[:url].present?, url.inspect
    end
  end

  def test_legacy_bookmark_with_a_non_http_url_can_still_be_deleted_and_renamed
    bookmark = Bookmark.create!(user_id: users(:one).id, title: 'Legacy', url: 'https://example.com/legacy')
    bookmark.update_column(:url, 'javascript:alert(1)')
    bookmark.reload

    assert bookmark.update(title: 'Renamed')
    bookmark.destroy_logically!
    assert bookmark.reload.deleted?
  end

  def test_bookmark_under_a_deleted_folder_can_still_be_deleted
    folder = Bookmark.create!(user_id: users(:one).id, title: 'Folder', url: nil)
    bookmark = Bookmark.create!(user_id: users(:one).id, title: 'Child', url: 'https://example.com/c', parent_id: folder.id)
    folder.destroy_logically!

    bookmark.reload.destroy_logically!
    assert bookmark.reload.deleted?
  end

  def test_moving_into_a_deleted_folder_is_still_rejected
    folder = Bookmark.create!(user_id: users(:one).id, title: 'Folder', url: nil)
    folder.destroy_logically!
    bookmark = Bookmark.create!(user_id: users(:one).id, title: 'Child', url: 'https://example.com/c')

    assert_not bookmark.update(parent_id: folder.id)
    assert bookmark.errors[:parent_id].present?
  end
end
