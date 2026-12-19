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
