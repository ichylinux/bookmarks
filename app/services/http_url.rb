# Parses user-supplied URLs the way browsers accept them.
#
# Ruby 3.4's URI.parse rejects raw non-ASCII characters and spaces
# (https://ja.wikipedia.org/wiki/日本), so those are retried after
# Addressable percent-encodes the path and punycodes the host.
module HttpUrl
  # Browsers drop tabs and newlines anywhere and C0 controls/spaces at the ends,
  # so "java\tscript:" or "\u0001javascript:" would still run as javascript:.
  CONTROL_CHARS = /[\u0000-\u001f\u007f]/

  # Returns a URI (with an ASCII-only string form), or nil when unparseable.
  def self.parse(raw)
    str = raw.to_s.strip
    return if str.empty? || str.match?(CONTROL_CHARS)

    begin
      URI.parse(str)
    rescue URI::InvalidURIError
      URI.parse(Addressable::URI.parse(str).normalize.to_s)
    end
  rescue URI::InvalidURIError, Addressable::URI::InvalidURIError, ArgumentError, TypeError
    nil
  end

  # An absolute http(s) URL with a host, or a relative reference.
  def self.http_or_relative?(raw)
    uri = parse(raw)
    return false unless uri
    return true if uri.scheme.nil? && uri.host.nil?

    absolute_http?(uri)
  end

  def self.absolute_http?(uri)
    uri.is_a?(URI::HTTP) && uri.host.present?
  end
end
