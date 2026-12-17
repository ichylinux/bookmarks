class SafeHttp
  MAX_REDIRECTS = 3

  def self.get(raw_url, resolver: Resolv)
    current = raw_url.to_s
    redirects = 0

    loop do
      uri = SafeOutboundUrl.parse!(current, resolver: resolver)
      response = connection.get(uri.to_s)
      status = response.respond_to?(:status) ? response.status.to_i : 200
      location = response.respond_to?(:headers) ? response.headers['location'] : nil
      break response unless status.between?(300, 399) && location.present?

      redirects += 1
      raise SafeOutboundUrl::Error if redirects > MAX_REDIRECTS

      current = URI.join(uri.to_s, location.to_s).to_s
    end
  end

  def self.connection
    Faraday.new do |faraday|
      faraday.options.timeout = 5
      faraday.options.open_timeout = 5
    end
  end
  private_class_method :connection
end
