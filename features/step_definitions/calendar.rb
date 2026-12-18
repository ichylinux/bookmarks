CALENDAR_MONTH_OFFSETS = { '先月' => -1, '今月' => 0, '翌月' => 1 }.freeze

def navigate_to_calendar_gadget_column!
  return if has_selector?('#calendar', visible: true, wait: 1)

  all('button.portal-column-tab').each do |tab|
    tab.click
    return if has_selector?('#calendar', visible: true, wait: 1)
  end
end

def calendar_month_text(offset)
  (Date.today.beginning_of_month >> offset).strftime('%Y年%-m月')
end

もし /^カレンダーガジェットが表示されたトップページを開きます。$/ do
  sign_in user
  visit root_path
  navigate_to_calendar_gadget_column!
  assert has_selector?('#calendar .gadget-title-text', exact_text: 'カレンダー', visible: true),
         'カレンダーガジェットが表示されていません'
  capture
end

ならば /^カレンダーに今月が表示されます。$/ do
  within '#calendar' do
    assert has_selector?('table.calendar caption span', exact_text: calendar_month_text(0), wait: 10),
           'カレンダーに今月が表示されていません'
    assert has_no_text?('カレンダーを読み込み中・・・')
  end
  capture
end

もし /^カレンダーの「(前の月|次の月)」を押すと(先月|今月|翌月)が表示されます。$/ do |link, month|
  within '#calendar' do
    assert has_selector?('table.calendar', wait: 10)
    click_link link
    assert has_selector?('table.calendar caption span', exact_text: calendar_month_text(CALENDAR_MONTH_OFFSETS.fetch(month)), wait: 10),
           "カレンダーに#{month}が表示されていません"
  end
  capture
end

もし /^設定画面で カレンダーを表示する のチェックを外して保存します。$/ do
  sign_in user
  visit '/preferences#gadgets'
  uncheck 'カレンダーを表示する'
  click_on '保存'
  assert has_text?(PreferencesReset::SAVED_FLASH, wait: 5)
  capture
end

ならば /^トップページにカレンダーガジェットが表示されません。$/ do
  visit root_path
  assert has_selector?('.portal'), 'トップページのポータルが表示されていません'
  assert has_no_selector?('#calendar', visible: :all), 'カレンダーガジェットが表示されています'
  capture
end
