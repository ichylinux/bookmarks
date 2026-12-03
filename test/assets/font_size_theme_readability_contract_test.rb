require 'test_helper'

class FontSizeThemeReadabilityContractTest < ActiveSupport::TestCase
  def setup
    @common = Rails.root.join('app/assets/stylesheets/common.css.scss').read
    @modern = Rails.root.join('app/assets/stylesheets/themes/modern.css.scss').read
    @classic = Rails.root.join('app/assets/stylesheets/themes/classic.css.scss').read
    @simple = Rails.root.join('app/assets/stylesheets/themes/simple.css.scss').read
  end

  test 'common scss defines device-aware medium baseline and relative scale classes' do
    assert_includes @common, '--font-size-medium-baseline: 14px'
    assert_includes @common, '--font-size-medium-baseline: 16px'
    assert_includes @common, '--font-size-scale: 0.875'
    assert_includes @common, '--font-size-scale: 1.125'
    assert_includes @common, 'calc(var(--font-size-medium-baseline) * var(--font-size-scale))'
  end

  test 'simple note surfaces use rem values for readability scaling' do
    assert_match(/#notes-page[\s\S]*font-size:\s*0\.875rem/, @simple)
    assert_match(/\.note-body[\s\S]*font-size:\s*0\.875rem/, @simple)
    assert_match(/\.note-timestamp[\s\S]*font-size:\s*0\.8125rem/, @simple)
  end

  test 'simple history surfaces use rem values for readability scaling' do
    assert_match(/\.history-empty\s*\{[^}]*font-size:\s*0\.875rem/, @simple)
    assert_match(/\.history-entry\s*\{[^}]*display:\s*grid/, @common)
    assert_no_match(/\.history-entry[\s\S]*?>\s*a\s*\{[^}]*font-size\s*:/, @simple)
    assert_no_match(/\.history-meta\s*\{[^}]*font-size\s*:/, @simple)
  end

  test 'common history title link is 0.875rem and meta is 0.8125rem' do
    assert_match(/\.history-entry[\s\S]*?>\s*a\s*\{[^}]*font-size:\s*0\.875rem/, @common)
    meta = @common[/\.history-meta\s*\{[^}]*\}/]
    assert_match(/font-size:\s*0\.8125rem/, meta)
    assert_no_match(/font-size:\s*0\.875rem/, meta)
  end

  test 'modern and classic do not declare history title or meta font size' do
    [@modern, @classic].each do |theme|
      assert_no_match(/\.history-entry\b[\s\S]{0,1200}?font-size\s*:/, theme)
      assert_no_match(/\.history-meta\b[\s\S]{0,400}?font-size\s*:/, theme)
    end
  end
end
