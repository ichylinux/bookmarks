source 'https://rubygems.org', cooldown: 7
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '~> 3.4.0'
gem 'rails', '~> 8.1.0'

gem 'acts_as_tree'
gem 'addressable'
gem 'bootsnap', require: false
gem 'daddy'
gem 'devise'
gem 'devise-i18n'
gem 'devise-two-factor', '~> 6.0'
gem 'rqrcode', '~> 2.0'
gem 'faraday'
gem 'faraday_middleware'
gem 'feedjira'
gem 'holiday_jp'
gem 'i18n-js'
gem 'jquery-rails'
gem 'jquery-ui-rails'
gem 'nokogiri', force_ruby_platform: true
gem 'omniauth'
gem 'omniauth-oauth2', '~> 1.9'
gem 'omniauth-google-oauth2'
gem 'omniauth-facebook'
gem 'omniauth-rails_csrf_protection'
gem 'omniauth-twitter2'
gem 'kaminari'
gem 'puma'
gem 'rails-i18n', '~> 8.0'
gem 'sass-rails', '>= 6'
gem 'uglifier', '>= 1.3.0'

group :itamae do
  gem 'mysql2', '>= 0.4.4', '< 0.6.0'
end

group :development, :test do
  gem 'bundler-audit', require: false
  gem 'byebug'
  gem 'cucumber'
  gem 'dotenv-rails'
end

group :development do
  gem 'rails-erd'
  gem 'ruby-graphviz'
  gem 'web-console', '>= 3.3.0'
end

group :test do
  gem 'capybara'
  gem 'ci_reporter', require: false
  gem 'closer', require: false
  gem 'cucumber-rails', require: false
  gem 'database_cleaner', require: false
  gem 'minitest', '~> 5.0'
  gem 'minitest-reporters'
  gem 'selenium-webdriver'
  gem 'simplecov', require: false
  gem 'webmock'
end
