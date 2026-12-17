module ApplicationHelper
  def safe_link_to(title, url, options = nil, **kwargs)
    html_options = (options || {}).merge(kwargs)
    href = http_href(url)
    return content_tag(:span, title) unless href

    link_to(title, href, **html_options)
  end

  def http_href(url)
    raw = url.to_s.strip
    return if raw.blank?

    uri = URI.parse(raw)
    return raw if uri.scheme.nil? && uri.host.nil?
    return raw if uri.is_a?(URI::HTTP) && uri.host.present?

    nil
  rescue URI::InvalidURIError, ArgumentError
    nil
  end

  # Returns changelog entries sorted by date (descending), capped at 10.
  # Entries are defined under landing.changelog.entries in each locale YAML.
  # The :date field is a YYYY-MM-DD string; ISO 8601 format sorts correctly
  # with plain string comparison.
  def changelog_entries
    I18n.t('landing.changelog.entries', default: [])
        .sort_by { |entry| entry[:date] }
        .reverse
        .first(10)
  end

  # VIS-02: Returns "link--visited" when the normalized URL is in visited_set,
  # "" otherwise. Delegates normalization to VisitedLink.normalize_url so
  # fragment-stripped URLs match stored values consistently.
  def visited_link_class(visited_set, url)
    normalized = VisitedLink.normalize_url(url)
    visited_set&.include?(normalized) ? "link--visited" : ""
  end

  def entry_like_button_classes(liked_set, url)
    normalized = VisitedLink.normalize_url(url)
    liked_set&.include?(normalized) ? 'entry-like-btn entry-like-btn--active' : 'entry-like-btn'
  end

  def entry_like_aria_pressed(liked_set, url)
    normalized = VisitedLink.normalize_url(url)
    liked_set&.include?(normalized) ? 'true' : 'false'
  end

  # Sign-in / sign-up: brand panel already shows logo + name; hide site header on narrow viewports.
  def auth_flow_page?
    !user_signed_in? && devise_controller? && %w[sessions registrations].include?(controller_name)
  end

  LOGGED_IN_BEFORE_STORAGE_KEY = 'bookmarksHasLoggedIn'
  THEME_STORAGE_KEY = 'bookmarksTheme'
  PENDING_VISITED_LINKS_STORAGE_KEY = 'bookmarksPendingVisitedLinks'
  MASTODON_INSTANCE_STORAGE_KEY = 'bookmarksMastodonInstance'
  EXPLICIT_LANDING_PARAM = :landing

  def guest_root_landing_page?
    !user_signed_in? && controller_name == 'welcome' && action_name == 'index'
  end

  def explicit_landing_request?
    params[EXPLICIT_LANDING_PARAM].present?
  end

  def simple_nav_welcome_home_current?
    controller_name == 'welcome' && action_name == 'index'
  end

  def simple_nav_notes_current?
    controller_name == 'notes' && action_name == 'index'
  end

  def simple_nav_feed_histories_current?
    controller_name == 'feed_article_histories' && action_name == 'index'
  end
end
