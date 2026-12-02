require 'test_helper'

class AuthThemeSkinContractTest < ActiveSupport::TestCase
  def setup
    @classic = Rails.root.join('app/assets/stylesheets/themes/classic.css.scss').read
    @simple = Rails.root.join('app/assets/stylesheets/themes/simple.css.scss').read
  end

  test 'classic auth brand panel is flat and disables the glow' do
    assert_match(
      /\.classic \.auth-brand-panel \{[^}]*background:\s*#f5f5f5/m,
      @classic
    )
    assert_match(
      /\.classic \.auth-brand-panel::before \{[^}]*(?:background:\s*none|content:\s*none)/m,
      @classic
    )
  end

  test 'simple auth hides the brand panel and narrows the page' do
    assert_match(
      /\.simple \.auth-brand-panel \{[^}]*display:\s*none/m,
      @simple
    )
    assert_match(
      /\.simple \.auth-page \{[^}]*max-width:\s*480px/m,
      @simple
    )
  end
end
