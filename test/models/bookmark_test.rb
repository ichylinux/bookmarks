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
end
