class Bookmark < ApplicationRecord
  include Crud::ByUser

  belongs_to :user
  acts_as_tree order: 'title'

  scope :folders, -> { where(url: nil) }
  scope :files, -> { where.not(url: nil) }

  validates :title, presence: true
  validate :url_validation
  validate :url_must_be_http_or_https
  validate :validate_nesting_depth

  def folder?
    url.nil? || url.blank?
  end

  def file?
    url.present?
  end

  private

  def url_validation
    if folder?
      # フォルダの場合はurlがnilまたは空文字列でなければならない
      if url.present?
        errors.add(:url, 'must be blank for folders')
      end
    else
      # ファイルの場合はurlが必須
      if url.blank?
        errors.add(:url, "can't be blank for files")
      end
    end
  end

  def validate_nesting_depth
    # フォルダはルートレベルでなければならない（parent_idはnil）
    if folder? && parent_id.present?
      errors.add(:parent_id, "folders must be at root level")
      return
    end

    return unless parent_id.present?

    # 自分自身を親に設定することはできない
    if parent_id == id
      errors.add(:parent_id, "can't be set to itself")
      return
    end

    parent = Bookmark.find_by(id: parent_id)
    return if parent&.user_id == user_id && parent.folder? && !parent.deleted?

    errors.add(:parent_id, :invalid)
  end

  def url_must_be_http_or_https
    return if url.blank?

    raw = url.to_s.strip
    uri = URI.parse(raw)
    return if uri.scheme.nil? && uri.host.nil?
    return if (uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)) && uri.host.present?

    errors.add(:url, :invalid)
  rescue URI::InvalidURIError
    errors.add(:url, :invalid)
  end
end
