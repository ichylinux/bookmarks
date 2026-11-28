require 'test_helper'

# Todo list priority glyphs align under the gadget header icon without shifting row layout.
class TodoGadgetPriorityInsetCssContractTest < ActiveSupport::TestCase
  def setup
    @todos = Rails.root.join('app/assets/stylesheets/todos.css.scss').read
  end

  test 'todos.css.scss keeps list row inset and only nudges priority glyph padding' do
    assert_match(
      /\.todo\s*\{[\s\S]*?ol\s*\{[\s\S]*?padding-left:\s*0;/,
      @todos,
      'todos.css.scss must keep ol padding-left: 0 (todo-specific list inset).'
    )

    assert_match(
      /\.todo\s*\{[\s\S]*?li\s*\{[\s\S]*?margin-left:\s*0\.2em/,
      @todos,
      'todos.css.scss must keep li margin-left: 0.2em so highlight inset is unchanged.'
    )

    assert_no_match(
      /\.todo\s+li\s*\{[\s\S]*?display:\s*table/,
      @todos,
      'todos.css.scss must not reflow list rows as display:table for priority alignment.'
    )

    assert_match(
      /&:not\(:has\(form\.todo\)\)[\s\S]*?display:\s*flex/,
      @todos,
      'todos.css.scss must lay out list rows with flex (same rhythm as .gadget-entry).'
    )

    assert_no_match(
      /\.todo\s*\{[\s\S]*?\.priority_1[\s\S]*?fixed-priority-width/,
      @todos,
      'todos.css.scss must not fixed-width priority labels on list rows (only form column).'
    )

    assert_match(
      /\$todo-priority-glyph-padding-left:\s*calc\(2px \+ 0\.375em\)/,
      @todos,
      'todos.css.scss must define priority glyph padding from gadget header icon inset.'
    )

    assert_match(
      /span:first-child[\s\S]*?padding-left:\s*\$todo-priority-glyph-padding-left/,
      @todos,
      'todos.css.scss must apply $todo-priority-glyph-padding-left on list priority spans.'
    )
  end
end