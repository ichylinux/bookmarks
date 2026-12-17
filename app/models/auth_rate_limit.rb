module AuthRateLimit
  STORE = ActiveSupport::Cache::MemoryStore.new
  LIMIT = 10
  WINDOW = 3.minutes

  def self.store
    STORE
  end
end
