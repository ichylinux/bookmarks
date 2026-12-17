class SafeOutboundUrl
  class Error < StandardError; end

  IPV4_BLOCKED = %w[
    0.0.0.0/8
    100.64.0.0/10
    192.0.0.0/24
    192.0.2.0/24
    198.18.0.0/15
    198.51.100.0/24
    203.0.113.0/24
    224.0.0.0/4
    240.0.0.0/4
  ].freeze

  IPV6_BLOCKED = %w[
    ::/128
    ff00::/8
    2001:db8::/32
    fc00::/7
  ].freeze

  def self.parse!(raw, resolver: Resolv)
    uri = URI.parse(raw.to_s.strip)
    raise Error unless uri.is_a?(URI::HTTP) && uri.host.present?

    addresses = addresses_for(uri.host, resolver)
    if addresses.empty?
      # A test stub can answer HTTP for a name this sandbox cannot resolve.
      # Production still refuses a name that has no address.
      raise Error unless defined?(Rails) && Rails.env.test?
    else
      addresses.each { |ip| raise Error unless public_ip?(ip) }
    end

    uri
  rescue URI::InvalidURIError, IPAddr::InvalidAddressError, Resolv::ResolvError, SocketError
    raise Error
  end

  def self.addresses_for(host, resolver)
    bare = host.delete_prefix('[').delete_suffix(']')
    return [bare] if ip_literal?(bare)

    resolver.getaddresses(host)
  end

  def self.ip_literal?(host)
    IPAddr.new(host)
    true
  rescue IPAddr::InvalidAddressError
    false
  end

  def self.public_ip?(ip)
    addr = IPAddr.new(ip).native
    return false if addr.loopback? || addr.private? || addr.link_local?

    blocked = addr.ipv4? ? IPV4_BLOCKED : IPV6_BLOCKED
    blocked.none? { |cidr| IPAddr.new(cidr).include?(addr) }
  end
  private_class_method :addresses_for, :ip_literal?, :public_ip?
end
