class Bookmarklet < ApplicationRecord
  belongs_to :user

  MAX_TITLE_LENGTH = 2083
  MAX_URL_LENGTH = 2083

  validates :url, presence: true, length: { maximum: MAX_URL_LENGTH }
  validates :title, presence: true, length: { maximum: MAX_TITLE_LENGTH }

  def self.normalize_url(url)
    VisitedLink.normalize_url(url)
  end

  def self.register!(user, url:, title: nil)
    normalized = normalize_url(url)
    stripped_title = title.to_s.strip
    resolved_title = stripped_title.presence || normalized
    resolved_title = resolved_title.to_s.byteslice(0, MAX_TITLE_LENGTH)

    existing = normalized.present? ? find_by(user_id: user.id, url: normalized) : nil
    if existing
      existing.update!(title: resolved_title)
      existing
    else
      create!(user_id: user.id, url: normalized, title: resolved_title)
    end
  end
end
