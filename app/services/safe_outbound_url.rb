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
    ::/96
    ::ffff:0:0:0/96
    100::/64
    2001::/32
    fec0::/10
    ff00::/8
    2001:db8::/32
    fc00::/7
    64:ff9b::/96
    2002::/16
  ].freeze

  class << self
    attr_accessor :allow_unresolved
  end
  self.allow_unresolved = false

  # A checked URL plus the address it must be fetched from. Connecting to
  # +ip+ (not re-resolving +uri.host+) closes the DNS-rebinding gap between
  # the check and the connection. +ip+ is nil only when allow_unresolved let
  # an unresolvable host through (test environment).
  Target = Struct.new(:uri, :ip)

  def self.parse!(raw, resolver: Resolv)
    resolve!(raw, resolver: resolver).uri
  end

  def self.resolve!(raw, resolver: Resolv)
    uri = HttpUrl.parse(raw)
    raise Error unless uri && HttpUrl.absolute_http?(uri)

    addresses = addresses_for(uri.host, resolver)
    if addresses.empty?
      raise Error unless allow_unresolved
    else
      addresses.each { |ip| raise Error unless public_ip?(ip) }
    end

    Target.new(uri, addresses.first&.to_s)
  rescue URI::InvalidURIError, IPAddr::InvalidAddressError, Resolv::ResolvError, SocketError
    raise Error
  end

  def self.addresses_for(host, resolver)
    bare = host.delete_prefix('[').delete_suffix(']')
    literal = canonical_ip(bare)
    return [literal] if literal

    resolver.getaddresses(host)
  end

  def self.canonical_ip(host)
    return host if ip_literal?(host)

    parts = decimal_parts(host)
    return if parts.nil?

    inet_aton(parts)
  end

  def self.decimal_parts(host)
    return unless host.match?(/\A(?:0x[0-9a-f]+|\d+)(?:\.(?:0x[0-9a-f]+|\d+)){0,3}\z/i)

    host.split('.').map { |part| integer_part(part) }
  end

  def self.integer_part(part)
    if part.match?(/\A0x[0-9a-f]+\z/i)
      Integer(part)
    elsif part.match?(/\A0\d+\z/)
      Integer(part, 8)
    else
      Integer(part)
    end
  rescue ArgumentError
    nil
  end

  def self.inet_aton(parts)
    return if parts.any?(&:nil?)

    case parts.length
    when 1
      ipv4(parts[0])
    when 2
      a, b = parts
      return if a > 0xff || b > 0xffffff

      ipv4((a << 24) | b)
    when 3
      a, b, c = parts
      return if a > 0xff || b > 0xff || c > 0xffff

      ipv4((a << 24) | (b << 16) | c)
    when 4
      return if parts.any? { |part| part > 0xff }

      parts.join('.')
    end
  end

  def self.ipv4(number)
    return if number.negative? || number > 0xffffffff

    [number].pack('N').unpack('C4').join('.')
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
  private_class_method :addresses_for, :canonical_ip, :decimal_parts, :integer_part, :inet_aton, :ipv4,
                       :ip_literal?, :public_ip?
end
