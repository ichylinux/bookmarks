module AuthRateLimit
  LIMIT = 10
  # Failed sign-ins from one IP across all accounts. Higher than LIMIT so people
  # sharing one address (office or carrier NAT) do not lock each other out.
  IP_LIMIT = 30
  WINDOW = 3.minutes

  # The test environment uses :null_store, which would disable every limit.
  TEST_STORE = ActiveSupport::Cache::MemoryStore.new

  # Rails.cache (file store by default in production) is shared by every Puma
  # worker on the host and survives restarts, unlike a per-process MemoryStore.
  def self.store
    Rails.env.test? ? TEST_STORE : Rails.cache
  end

  # Counters for a password sign-in attempt: { cache_key => limit }.
  def self.sign_in_counters(ip, email)
    counters = { "auth-fail:ip:#{ip}" => IP_LIMIT }
    normalized = email.to_s.strip.downcase
    if normalized.present?
      counters["auth-fail:email:#{Digest::SHA256.hexdigest(normalized)}"] = LIMIT
    end
    counters
  end

  def self.blocked?(counters)
    counters.any? { |key, limit| store.read(key).to_i >= limit }
  end

  def self.record_failure(counters)
    counters.each_key { |key| store.increment(key, 1, expires_in: WINDOW) }
  end
end
