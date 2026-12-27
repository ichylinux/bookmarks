NOTE_SCOPE = '#notes-page .note-gadget'

もし /^シンプルテーマでノートを有効にしてサインインします。$/ do
  Note.where(user_id: user.id).delete_all
  sign_in user
  visit '/preferences#appearance'
  select 'シンプル', from: 'テーマ'
  find("[data-preferences-nav='gadgets']").click
  check 'ノートを表示する'
  click_on '保存'
  assert has_text?('設定を保存しました。')
end

もし /^モダンテーマでノートを有効にしてサインインします。$/ do
  Note.where(user_id: user.id).delete_all
  sign_in user
  visit '/preferences#appearance'
  select 'モダン', from: 'テーマ'
  find("[data-preferences-nav='gadgets']").click
  check 'ノートを表示する'
  click_on '保存'
  assert has_text?('設定を保存しました。')
end

もし /^ヘッダーのノートアイコンからノート画面を開きます。$/ do
  visit root_path
  find('a.head-note-btn[aria-label="ノート"]', match: :first).click
  assert has_selector?('#notes-page .note-gadget')
  assert_equal notes_path, current_path
end

もし /^ノートページを開きます。$/ do
  visit notes_path
  assert has_selector?('#notes-page .note-gadget')
  capture
end

もし /^メモに (.*?) と入力してメモを保存します。$/ do |body|
  @note_body = body
  within NOTE_SCOPE do
    find('textarea[name="note[body]"]').set(body)
  end
  click_on 'メモを保存'
  assert_equal notes_path, current_path
end

もし /^ノートページに (.*?) が先頭表示されます。$/ do |body|
  assert_equal @note_body, body if @note_body
  within NOTE_SCOPE do
    first_note_body = find('.note-item:first-child .note-body').text
    assert_equal body, first_note_body
  end
end

もし /^先頭メモを編集表示にします。$/ do
  within "#{NOTE_SCOPE} .note-item:first-child" do
    find('.note-item-display').double_click
    assert has_no_selector?('.note-item-edit-form[hidden]', wait: 3)
    assert has_button?('キャンセル')
  end
end

もし /^先頭メモの編集欄に (.*?) と入力します。$/ do |body|
  @editing_note_body = body
  within "#{NOTE_SCOPE} .note-item:first-child.note-item--editing" do
    find('textarea[name="note[body]"]').set(body)
  end
end

もし /^先頭メモの編集表示をキャンセルします。$/ do
  within "#{NOTE_SCOPE} .note-item:first-child.note-item--editing" do
    click_button 'キャンセル'
  end
  assert has_no_selector?("#{NOTE_SCOPE} .note-item:first-child.note-item--editing", wait: 3)
end

もし /^ノートページの先頭メモ本文は (.*?) のままです。$/ do |body|
  assert_not_equal @editing_note_body, body
  within NOTE_SCOPE do
    first_note_body = find('.note-item:first-child .note-body').text
    assert_equal body, first_note_body
  end
end

もし /^(\d+)行のメモを保存します。$/ do |count|
  body = (1..count.to_i).map { |i| "#{i}行目" }.join("\n")
  within NOTE_SCOPE do
    find('.note-gadget-form textarea').set(body)
  end
  click_on 'メモを保存'
  assert has_selector?("#{NOTE_SCOPE} .note-item:first-child .note-body", text: "#{count}行目")
end

もし /^先頭メモの編集欄の末尾に(\d+)行追記します。$/ do |count|
  editing_note_textarea.send_keys(*(1..count.to_i).flat_map { |i| [:enter, "追記#{i}"] })
end

もし /^先頭メモの編集欄に本文がすべて収まっています。$/ do
  client_height, scroll_height = editing_note_textarea.evaluate_script('[this.clientHeight, this.scrollHeight]')
  assert_operator scroll_height, :<=, client_height
  capture
end

もし /^先頭メモの編集欄は既定の高さです。$/ do
  actual, default = editing_note_textarea.evaluate_script(<<~JS)
    (function(el) {
      const actual = el.offsetHeight;
      const inline = el.style.height;
      el.style.height = '';
      const initial = el.offsetHeight;
      el.style.height = inline;
      return [actual, initial];
    })(this)
  JS
  assert_in_delta default, actual, 1
end

もし /^先頭メモの編集欄を (\d+) ピクセルに広げます。$/ do |height|
  editing_note_textarea.execute_script("this.style.height = '#{height}px'")
end

もし /^先頭メモの編集欄の高さは (\d+) ピクセルのままです。$/ do |height|
  assert_equal height.to_i, editing_note_textarea.evaluate_script('this.offsetHeight')
end

もし /^先頭メモの編集欄の(\d+)行目を画面の中央に表示して改行を入力します。$/ do |line|
  textarea = editing_note_textarea
  textarea.execute_script(<<~JS, line.to_i)
    const lines = this.value.split('\\n');
    const caret = lines.slice(0, arguments[0]).join('\\n').length;
    this.setSelectionRange(caret, caret);
    const caretTop = this.getBoundingClientRect().top + window.scrollY + this.offsetHeight * arguments[0] / lines.length;
    window.scrollTo(0, caretTop - window.innerHeight / 2);
  JS
  @scroll_y_before_input = evaluate_script('window.scrollY')
  assert_operator @scroll_y_before_input, :>, 0
  page.driver.browser.action.send_keys(:enter).perform
  assert_equal 101, textarea.value.lines.size
end

もし /^画面のスクロール位置は入力前とほぼ同じです。$/ do
  assert_in_delta @scroll_y_before_input, evaluate_script('window.scrollY'), 60
end

もし /^画面をスマホ幅にします。$/ do
  resize_browser_window(390, 844)
  assert evaluate_script("window.matchMedia('(max-width: 767px)').matches")
end

# スマホ幅ではダブルクリックで編集表示にならないため、ダブルタップのイベントを送る
もし /^先頭メモを編集表示に切り替えます。$/ do
  find("#{NOTE_SCOPE} .note-item:first-child .note-item-display").execute_script(<<~JS)
    for (let i = 0; i < 2; i++) {
      const touch = new Touch({ identifier: i, target: this, clientX: 50, clientY: 50 });
      this.dispatchEvent(new TouchEvent('touchstart', { bubbles: true, cancelable: true, touches: [touch], changedTouches: [touch] }));
      this.dispatchEvent(new TouchEvent('touchend', { bubbles: true, cancelable: true, touches: [], changedTouches: [touch] }));
    }
  JS
  assert has_selector?("#{NOTE_SCOPE} .note-item:first-child.note-item--editing")
end

def editing_note_textarea
  find("#{NOTE_SCOPE} .note-item:first-child.note-item--editing textarea")
end
