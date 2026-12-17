require 'test_helper'

class SafeOutboundUrlTest < ActiveSupport::TestCase
  def test_rejects_nat64_and_6to4_literals
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://[64:ff9b::7f00:1]/') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://[2002:7f00:1::]/') }
  end

  def test_unresolved_name_is_rejected_unless_empty_lookups_are_allowed
    SafeOutboundUrl.allow_unresolved = false
    resolver = Class.new do
      def self.getaddresses(_host)
        []
      end
    end

    assert_raises(SafeOutboundUrl::Error) do
      SafeOutboundUrl.parse!('http://slashdot.jp/feed.xml', resolver: resolver)
    end
  end

  def test_rejects_abbreviated_loopback_hosts_even_when_empty_lookups_are_allowed
    SafeOutboundUrl.allow_unresolved = true
    resolver = Class.new do
      def self.getaddresses(_host)
        []
      end
    end

    %w[http://127.1/ http://2130706433/ http://0x7f000001/ http://0177.0.0.1/].each do |url|
      assert_raises(SafeOutboundUrl::Error, url) do
        SafeOutboundUrl.parse!(url, resolver: resolver)
      end
    end
  end

  def test_rejects_loopback_and_private_addresses
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://127.0.0.1/latest') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://10.1.2.3/feed') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://169.254.169.254/latest/meta-data') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('javascript:alert(1)') }
  end

  def test_rejects_a_hostname_that_resolves_to_a_private_address
    resolver = Class.new do
      def self.getaddresses(_host)
        ['10.0.0.8']
      end
    end

    assert_raises(SafeOutboundUrl::Error) do
      SafeOutboundUrl.parse!('http://metadata.internal/latest', resolver: resolver)
    end
  end

  def test_accepts_a_hostname_that_resolves_to_a_public_address
    resolver = Class.new do
      def self.getaddresses(_host)
        ['1.1.1.1']
      end
    end

    uri = SafeOutboundUrl.parse!('https://example.com/path', resolver: resolver)
    assert_equal 'example.com', uri.host
  end

  def test_does_not_follow_a_redirect_to_loopback
    WebMock.stub_request(:get, 'http://1.1.1.1/start')
           .to_return(status: 302, headers: { 'Location' => 'http://127.0.0.1/secret' })
    WebMock.stub_request(:get, 'http://127.0.0.1/secret')
           .to_return(status: 200, body: '<title>secret</title>')

    assert_raises(SafeOutboundUrl::Error) { SafeHttp.get('http://1.1.1.1/start') }
    assert_not_requested :get, 'http://127.0.0.1/secret'
  end

  def test_refuses_site_local_and_ipv4_translated_ipv6
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://[fec0::1]/') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://[::ffff:0:7f00:1]/') }
    assert_raises(SafeOutboundUrl::Error) { SafeOutboundUrl.parse!('http://[::7f00:1]/') }
  end

  def test_accepts_a_url_with_japanese_characters
    uri = SafeOutboundUrl.parse!('https://news.google.com/rss/search?q=東京&hl=ja', resolver: public_resolver)

    assert_equal 'news.google.com', uri.host
    assert_equal 'q=%E6%9D%B1%E4%BA%AC&hl=ja', uri.query
  end

  def test_resolve_returns_the_checked_address_for_pinning
    target = SafeOutboundUrl.resolve!('https://example.com/', resolver: public_resolver)

    assert_equal '1.1.1.1', target.ip
  end

  def test_pinned_adapter_connects_to_the_checked_address_not_a_fresh_lookup
    target = SafeOutboundUrl::Target.new(URI('https://example.com/'), '1.1.1.1')
    builder = Struct.new(:configure) do
      def adapter(_name, &block)
        self.configure = block
      end
    end.new

    SafeHttp.pinned_adapter(builder, target)
    http = Net::HTTP.new('example.com', 443)
    builder.configure.call(http)

    assert_equal '1.1.1.1', http.ipaddr
    assert_equal 'example.com', http.address
  end

  def test_fetches_a_url_with_japanese_characters
    WebMock.stub_request(:get, 'https://example.com/wiki/%E6%97%A5%E6%9C%AC')
           .to_return(status: 200, body: '<title>ok</title>')

    response = SafeHttp.get('https://example.com/wiki/日本', resolver: public_resolver)
    assert_equal '<title>ok</title>', response.body
  end

  private

  def public_resolver
    Class.new do
      def self.getaddresses(_host)
        ['1.1.1.1']
      end
    end
  end
end
