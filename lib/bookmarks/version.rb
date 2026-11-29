# frozen_string_literal: true

require 'open3'

module Bookmarks
  class Version
    UNKNOWN = 'unknown'

    def self.display
      tag = ENV['RELEASE_TAG'].presence
      return tag if tag
      return git_describe if git_fallback_env?

      UNKNOWN
    end

    def self.git_fallback_env?
      Rails.env.development? || Rails.env.test?
    end

    def self.git_describe
      return @git_describe if @git_describe_computed

      @git_describe_computed = true
      root = Rails.root.to_s
      unless File.directory?(File.join(root, '.git'))
        @git_describe = nil
        return @git_describe
      end

      output, status = Open3.capture2e('git', '-C', root, 'describe', '--tags', '--always', '--dirty')
      @git_describe = status.success? ? output.strip.presence : nil
    rescue StandardError
      @git_describe = nil
    end
    private_class_method :git_fallback_env?, :git_describe
  end
end