# frozen_string_literal: true

module PreferencesReset
  PREF = 'user[preference_attributes]'.freeze
  SAVED_FLASH = /設定を保存しました。|Preferences saved\./

  def reset_preferences_via_browser!
    return if Capybara.current_driver == :rack_test

    attempts = 0
    begin
      attempts += 1
      fill_and_save_default_preferences!
    rescue Selenium::WebDriver::Error::UnknownError
      raise if attempts >= 2

      retry
    end
  end

  def select_option_value(field_name, value)
    page.execute_script(<<~JS, field_name, value.to_s)
      const select = document.querySelector(`select[name="${arguments[0]}"]`);
      if (!select) throw new Error(`missing select: ${arguments[0]}`);
      select.value = arguments[1];
      select.dispatchEvent(new Event('change', { bubbles: true }));
    JS
  end

  def set_checkbox(field_name, checked)
    page.execute_script(<<~JS, field_name, checked)
      const el = document.querySelector(`input[type="checkbox"][name="${arguments[0]}"]`);
      if (!el) throw new Error(`missing checkbox: ${arguments[0]}`);
      el.checked = arguments[1];
      el.dispatchEvent(new Event('change', { bubbles: true }));
    JS
  end

  private

  def fill_and_save_default_preferences!
    visit '/preferences#appearance'
    assert has_selector?('form.preferences-form')
    assert has_selector?('[data-preferences-page].preferences-page--sections', wait: 10)

    select_option_value "#{PREF}[locale]", 'ja'
    select_option_value "#{PREF}[theme]", 'modern'
    set_checkbox("#{PREF}[open_links_in_new_tab]", false) if find_field("#{PREF}[open_links_in_new_tab]", visible: :all).checked?

    select_option_value "#{PREF}[default_priority]", Todo::PRIORITY_NORMAL.to_s
    set_checkbox("#{PREF}[use_bookmark]", true) unless find_field("#{PREF}[use_bookmark]", visible: :all).checked?
    set_checkbox("#{PREF}[use_note]", false) if find_field("#{PREF}[use_note]", visible: :all).checked?
    set_checkbox("#{PREF}[use_todo]", false) if find_field("#{PREF}[use_todo]", visible: :all).checked?
    set_checkbox("#{PREF}[use_calendar]", true) unless find_field("#{PREF}[use_calendar]", visible: :all).checked?
    set_checkbox("#{PREF}[use_feed_article_histories]", true) unless find_field("#{PREF}[use_feed_article_histories]", visible: :all).checked?

    page.execute_script(<<~JS)
      const btn = document.querySelector('[data-preferences-nav="portal"]');
      btn.scrollIntoView({ block: 'center' });
      btn.click();
    JS
    assert_selector "[data-preferences-panel='portal'].preferences-panel--active", wait: 5

    select_option_value "#{PREF}[portal_column_count]", '4'
    assert_selector '[data-portal-width-list] [data-portal-width-slider]', count: 4, wait: 5
    select_option_value "#{PREF}[portal_column_count]", '3'
    assert_selector '[data-portal-width-list] [data-portal-width-slider]', count: 3, wait: 5
    widths_sum = page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll('[data-portal-width-hidden]'))
        .reduce((sum, input) => sum + parseInt(input.value, 10), 0)
    JS
    assert_equal 100, widths_sum

    page.execute_script(<<~JS)
      document.querySelectorAll('[data-portal-width-hidden]').forEach((input) => input.remove());
      document.querySelector('form.preferences-form input[type=submit]').click();
    JS
    assert has_text?(SAVED_FLASH, wait: 10)
  end

end

World(PreferencesReset)
