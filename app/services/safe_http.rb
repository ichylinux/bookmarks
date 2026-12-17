class SafeHttp
  MAX_REDIRECTS = 3
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 5

  def self.get(raw_url, resolver: Resolv)
    current = raw_url.to_s
    redirects = 0

    loop do
      target = SafeOutboundUrl.resolve!(current, resolver: resolver)
      response = connection(target).get(target.uri.to_s)
      status = response.respond_to?(:status) ? response.status.to_i : 200
      location = response.respond_to?(:headers) ? response.headers['location'] : nil
      break response unless status.between?(300, 399) && location.present?

      redirects += 1
      raise SafeOutboundUrl::Error if redirects > MAX_REDIRECTS

      current = join(target.uri, location)
    end
  end

  # A Faraday connection for +raw_url+'s origin that connects only to the
  # address SafeOutboundUrl checked. The request still carries the original
  # Host header and TLS SNI/certificate name, because Net::HTTP keeps
  # +address+ as the hostname and uses +ipaddr+ only for the socket.
  def self.pinned_connection(raw_url, open_timeout: OPEN_TIMEOUT, timeout: READ_TIMEOUT, resolver: Resolv, &block)
    target = SafeOutboundUrl.resolve!(raw_url, resolver: resolver)
    origin = "#{target.uri.scheme}://#{target.uri.host}:#{target.uri.port}"
    connection(target, url: origin, open_timeout: open_timeout, timeout: timeout, &block)
  end

  # Faraday builder block for clients (such as OAuth2::Client) that build
  # their own connection: the adapter is pinned to the checked address.
  def self.pinned_adapter(builder, target)
    ip = target.ip
    builder.adapter :net_http do |http|
      http.ipaddr = ip if ip
    end
  end

  def self.connection(target, url: nil, open_timeout: OPEN_TIMEOUT, timeout: READ_TIMEOUT)
    Faraday.new(url: url) do |faraday|
      faraday.options.timeout = timeout
      faraday.options.open_timeout = open_timeout
      yield faraday if block_given?
      pinned_adapter(faraday, target)
    end
  end
  private_class_method :connection

  def self.join(base, location)
    Addressable::URI.join(base.to_s, location.to_s).normalize.to_s
  rescue Addressable::URI::InvalidURIError, ArgumentError, TypeError
    raise SafeOutboundUrl::Error
  end
  private_class_method :join
end
