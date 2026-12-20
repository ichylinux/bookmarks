require 'uri'

class Bookmarklet < ApplicationRecord
  include Crud::ByUser

  belongs_to :user

  scope :not_done, -> { where(done: false) }
  scope :done_reads, -> { where(done: true) }

  MAX_TITLE_LENGTH = 255
  MAX_URL_LENGTH = 2083
  URL_INDEX_PREFIX_LENGTH = 766

  validates :url, presence: true, length: { maximum: MAX_URL_LENGTH }
  validates :title, presence: true, length: { maximum: MAX_TITLE_LENGTH }
  validate :url_must_be_http_or_https

  def self.normalize_url(url)
    VisitedLink.normalize_url(url)
  end

  def self.register!(user, url:, title: nil)
    normalized = normalize_url(url)
    stripped_title = title.to_s.strip
    resolved_title = stripped_title.presence || normalized

    existing = find_by_url_key(user.id, normalized)
    if existing
      existing.update!(title: resolved_title, deleted: false, done: false)
      existing
    else
      begin
        create!(user_id: user.id, url: normalized, title: resolved_title)
      rescue ActiveRecord::RecordNotUnique
        existing = find_by_url_key(user.id, normalized)
        raise unless existing

        existing.update!(title: resolved_title, deleted: false, done: false)
        existing
      end
    end
  end

  def self.find_by_url_key(user_id, normalized)
    return nil if normalized.blank?

    find_by(user_id: user_id, url: normalized) ||
      where(user_id: user_id)
        .where('LEFT(url, ?) = LEFT(?, ?)', URL_INDEX_PREFIX_LENGTH, normalized, URL_INDEX_PREFIX_LENGTH)
        .first
  end

  private

  def url_must_be_http_or_https
    return if url.blank?

    uri = URI.parse(url.to_s)
    return if (uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)) && uri.host.present?

    errors.add(:url, :invalid)
  rescue URI::InvalidURIError
    errors.add(:url, :invalid)
  end
end