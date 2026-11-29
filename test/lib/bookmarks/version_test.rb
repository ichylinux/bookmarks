# frozen_string_literal: true

require 'test_helper'

class Bookmarks::VersionTest < ActiveSupport::TestCase
  def test_version_display_uses_env_when_present
    with_release_tag('v1.37.1-42') do
      assert_equal 'v1.37.1-42', Bookmarks::Version.display
    end
  end

  def test_version_display_shows_unknown_in_production_without_release_tag
    reset_git_describe_cache!
    with_rails_env('production') do
      without_release_tag do
        assert_equal Bookmarks::Version::UNKNOWN, Bookmarks::Version.display
      end
    end
  ensure
    reset_git_describe_cache!
  end

  private

  def reset_git_describe_cache!
    Bookmarks::Version.remove_instance_variable(:@git_describe) if
      Bookmarks::Version.instance_variable_defined?(:@git_describe)
    Bookmarks::Version.remove_instance_variable(:@git_describe_computed) if
      Bookmarks::Version.instance_variable_defined?(:@git_describe_computed)
  end

  def with_rails_env(env)
    previous = Rails.env
    Rails.env = ActiveSupport::StringInquirer.new(env)
    yield
  ensure
    Rails.env = previous
  end

  def with_release_tag(value)
    key = 'RELEASE_TAG'
    previous = ENV[key]
    ENV[key] = value
    yield
  ensure
    if previous.nil?
      ENV.delete(key)
    else
      ENV[key] = previous
    end
  end

  def without_release_tag
    key = 'RELEASE_TAG'
    previous = ENV[key]
    ENV.delete(key)
    yield
  ensure
    if previous.nil?
      ENV.delete(key)
    else
      ENV[key] = previous
    end
  end
end