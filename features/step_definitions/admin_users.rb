# frozen_string_literal: true

もし /^ユーザー一覧ページを開きます。$/ do
  visit admin_users_path
  capture
end

ならば /^ユーザーテーブルが表示される$/ do
  assert page.has_css?('.admin-users__table'), 'ユーザーテーブルが表示されるはずです'
  assert page.has_content?('user@example.com'), '管理者ユーザーの行が表示されるはずです'
end

もし /^最終サインインから91日経ったテストユーザーを作成します。$/ do
  User.find_by!(email: 'user@example.com').update_columns(last_sign_in_at: 1.day.ago)
  @inactive_admin_user = User.create!(
    email: "inactive-cuke-#{SecureRandom.hex(4)}@example.com",
    password: Devise.friendly_token[0, 20]
  )
  @inactive_admin_user.update_columns(last_sign_in_at: 91.days.ago)
  Portal.where(user_id: @inactive_admin_user.id).update_all(updated_at: 91.days.ago, created_at: 91.days.ago)
end

もし /^「90日以上活動なし」の絞り込みを選択します。$/ do
  click_link I18n.t('admin.users.index.filter_inactive_activity', locale: :ja)
  capture
end

ならば /^作成したテストユーザーが一覧に表示される$/ do
  assert page.has_content?(@inactive_admin_user.email), '絞り込み後もテストユーザーが表示されるはずです'
end

ならば /^直近ログインした管理者ユーザーは一覧に表示されない$/ do
  within('.admin-users__table') do
    assert page.has_no_content?('user@example.com'), '直近ログインの管理者はテーブルに表示されないはずです'
  end
ensure
  @inactive_admin_user&.delete
end

もし /^作成したテストユーザーを選択して無効化の確認ページを開きます。$/ do
  check "user_ids_#{@inactive_admin_user.id}"
  click_button I18n.t('admin.users.index.deactivate_selected_button', locale: :ja)
  assert page.has_css?('h1', text: I18n.t('admin.users.confirm_deactivate_selected.title', locale: :ja)),
         '無効化の確認ページが表示されるはずです'
  assert page.has_content?(@inactive_admin_user.email), '対象ユーザーのメールが確認ページに表示されるはずです'
  capture
end

もし /^無効化を実行します。$/ do
  click_button I18n.t('admin.users.confirm_deactivate_selected.submit', locale: :ja)
  capture
end

ならば /^作成したテストユーザーが無効化される$/ do
  assert page.has_content?(I18n.t('admin.users.deactivate_selected.success', count: 1, locale: :ja)),
         '無効化の完了メッセージが表示されるはずです'
  assert page.has_no_css?("#user_ids_#{@inactive_admin_user.id}"), '無効化したユーザーは再度選択できないはずです'
  assert @inactive_admin_user.reload.deleted?, 'ユーザーが無効化されているはずです'
ensure
  @inactive_admin_user&.delete
end
