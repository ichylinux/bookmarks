# frozen_string_literal: true

require 'test_helper'

module Admin
  class UsersControllerTest < ActionDispatch::IntegrationTest
    SELECTED_ACTIONS = [
      [:get, :confirm_deactivate_selected_admin_users_path, 'deactivate_selected'],
      [:patch, :deactivate_selected_admin_users_path, 'deactivate_selected'],
      [:get, :confirm_purge_selected_admin_users_path, 'purge_selected'],
      [:delete, :purge_selected_admin_users_path, 'purge_selected']
    ].freeze

    def test_未ログインはサインインページへリダイレクトされる
      get admin_users_path
      assert_redirected_to new_user_session_path
    end

    def test_非管理者は404を返す
      sign_in users(:two)
      get admin_users_path
      assert_response :not_found
    end

    def test_管理者は200を返す
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert_select 'h1', text: I18n.t('admin.users.index.title', locale: :ja)
    end

    def test_テーブルに17カラムのヘッダーが表示される
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert_select 'table.admin-users__table thead th', count: 17
    end

    def test_ツイート数とツート数が表示される
      sign_in users(:one)
      u = users(:one)
      XAccount.create!(user: u, x_user_id: '99', username: 'testuser', selected: false)

      get admin_users_path
      assert_response :success
      assert_select 'table.admin-users__table thead th', text: I18n.t('admin.users.index.col_x_accounts_count', locale: :ja)
      assert_select 'table.admin-users__table thead th', text: I18n.t('admin.users.index.col_mastodon_accounts_count', locale: :ja)

      row = css_select('table.admin-users__table tbody tr').find { |tr| tr.text.include?(u.email) }
      cells = row.css('td').map { |td| td.text.strip }
      assert_equal '1', cells[10]
      assert_equal '1', cells[11]
    end

    def test_purgeable_user_shows_purge_link
      sign_in users(:one)
      u = purgeable_user!
      begin
        get admin_users_path
        assert_response :success
        assert_select "a[href=?]", confirm_purge_admin_user_path(u), text: I18n.t('admin.users.index.purge_button', locale: :ja)
      ensure
        u.delete if User.exists?(u.id)
      end
    end

    def test_non_purgeable_user_has_no_purge_link
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert_select "a[href=?]", confirm_purge_admin_user_path(users(:two)), count: 0
    end

    def test_confirm_purge_renders_for_purgeable_user
      sign_in users(:one)
      u = purgeable_user!
      begin
        get confirm_purge_admin_user_path(u)
        assert_response :success
        assert_select 'form[action=?][method=post]', admin_user_path(u)
        assert_select 'input[name=_method][value=delete]'
      ensure
        u.delete if User.exists?(u.id)
      end
    end

    def test_confirm_purge_redirects_when_not_purgeable
      sign_in users(:one)
      get confirm_purge_admin_user_path(users(:two))
      assert_redirected_to admin_users_path
      assert_equal I18n.t('admin.users.purge.not_purgeable', locale: :ja), flash[:alert]
    end

    def test_destroy_purges_purgeable_user
      sign_in users(:one)
      u = purgeable_user!
      email = u.email
      delete admin_user_path(u)
      assert_redirected_to admin_users_path
      assert_equal I18n.t('admin.users.purge.success', locale: :ja), flash[:notice]
      assert_not User.exists?(u.id)
      follow_redirect!
      assert_not response.body.include?(email)
    end

    def test_destroy_rejects_non_purgeable_user
      sign_in users(:one)
      u = users(:two)
      delete admin_user_path(u)
      assert_redirected_to admin_users_path
      assert_equal I18n.t('admin.users.purge.not_purgeable', locale: :ja), flash[:alert]
      assert User.exists?(u.id)
    end

    def test_destroy_requires_admin
      u = purgeable_user!
      begin
        sign_in users(:two)
        delete admin_user_path(u)
        assert_response :not_found
        assert User.exists?(u.id)
      ensure
        u.delete if User.exists?(u.id)
      end
    end

    def test_destroy_redirects_guest
      u = purgeable_user!
      begin
        delete admin_user_path(u)
        assert_redirected_to new_user_session_path
        assert User.exists?(u.id)
      ensure
        u.delete if User.exists?(u.id)
      end
    end

    def test_削除済みユーザーも一覧に表示される
      sign_in users(:one)
      u = User.create!(email: 'deleted_test@example.com', password: 'passwordpass',
                       otp_secret: User.generate_otp_secret)
      begin
        u.update_columns(deleted: true, deleted_at: Time.current)
        get admin_users_path
        assert_response :success
        assert response.body.include?(u.email)
      ensure
        u.destroy
      end
    end

    def test_Xアカウントなしのユーザーはx_user_nameが空
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert response.body.include?(users(:three).email)
    end

    def test_管理者フラグが正しく表示される
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert response.body.include?('✓')
      assert response.body.include?('—')
    end

    def test_ユーザー数が50以下のときページ送りは表示されない
      sign_in users(:one)
      get admin_users_path
      assert_response :success
      assert_select 'nav.pagination', count: 0
    end

    def test_inactive_activity_filter_shows_only_users_without_recent_activity
      sign_in users(:one)
      stale = User.create!(email: "inactive-filter-#{SecureRandom.hex(4)}@example.com",
                           password: Devise.friendly_token[0, 20])
      recent = User.create!(email: "active-filter-#{SecureRandom.hex(4)}@example.com",
                            password: Devise.friendly_token[0, 20])
      begin
        users(:one).update_columns(last_sign_in_at: 1.day.ago)
        stale.update_columns(last_sign_in_at: 91.days.ago)
        Portal.where(user_id: stale.id).update_all(updated_at: 91.days.ago, created_at: 91.days.ago)
        recent.update_columns(last_sign_in_at: 91.days.ago)
        Portal.where(user_id: recent.id).update_all(updated_at: 91.days.ago, created_at: 91.days.ago)
        VisitedLink.create!(
          user: recent,
          url: "https://example.com/#{SecureRandom.hex(4)}",
          visited_at: 1.day.ago
        )

        get admin_users_path(filter: Admin::UsersController::INACTIVE_ACTIVITY_FILTER)
        assert_response :success
        assert_select 'h1', text: I18n.t('admin.users.index.title_inactive_activity', locale: :ja)
        assert response.body.include?(stale.email)
        assert_not response.body.include?(recent.email)
      ensure
        [stale, recent].each { |u| u.delete if User.exists?(u.id) }
      end
    end

    def test_チェックボックスは無効化か完全削除ができる行にだけ表示される
      sign_in users(:one)
      stale = inactive_user!
      purgeable = purgeable_user!
      waiting = purgeable_user!
      waiting.update_columns(deleted_at: 89.days.ago)
      admin = inactive_user!
      admin.update_columns(admin: true)
      recent = inactive_user!
      recent.update_columns(current_sign_in_at: 1.day.ago)

      get admin_users_path
      assert_response :success
      [stale, purgeable].each { |u| assert_select "input[type=checkbox][name='user_ids[]'][value='#{u.id}']", count: 1 }
      [waiting, admin, recent].each { |u| assert_select "input[type=checkbox][value='#{u.id}']", count: 0 }
    end

    def test_無効化の確認画面は対象者だけを示し変更しない
      sign_in users(:one)
      stale = inactive_user!
      recent = inactive_user!
      recent.update_columns(current_sign_in_at: 1.day.ago)

      get confirm_deactivate_selected_admin_users_path(user_ids: [stale.id, recent.id])
      assert_response :success
      assert_select "form[action='#{deactivate_selected_admin_users_path}'] input[name=_method][value=patch]"
      assert_select "input[type=hidden][name='user_ids[]']", count: 1
      assert_select "input[type=hidden][name='user_ids[]'][value='#{stale.id}']"
      assert_select '.admin-users__selected li', count: 1, text: /#{stale.email}/
      assert_select 'p', text: I18n.t('admin.users.selected.excluded', count: 1, locale: :ja)
      assert_not stale.reload.deleted?
    end

    def test_完全削除の確認画面は対象者だけを示し変更しない
      sign_in users(:one)
      purgeable = purgeable_user!

      get confirm_purge_selected_admin_users_path(user_ids: [purgeable.id, users(:two).id])
      assert_response :success
      assert_select "form[action='#{purge_selected_admin_users_path}'] input[name=_method][value=delete]"
      assert_select "input[type=hidden][name='user_ids[]']", count: 1
      assert_select '.admin-users__selected li', count: 1, text: /#{purgeable.email}/
      assert_select 'p', text: I18n.t('admin.users.selected.excluded', count: 1, locale: :ja)
      assert User.exists?(purgeable.id)
    end

    def test_選択した活動なしユーザーだけを無効化する
      sign_in users(:one)
      stale = [inactive_user!, inactive_user!]
      recent = inactive_user!
      recent.update_columns(current_sign_in_at: 1.day.ago)

      patch deactivate_selected_admin_users_path, params: { user_ids: [*stale.map(&:id), recent.id] }
      assert_redirected_to admin_users_path
      assert_equal I18n.t('admin.users.deactivate_selected.success', count: 2, locale: :ja) +
                   I18n.t('admin.users.selected.skipped', count: 1, locale: :ja), flash[:notice]
      assert stale.all? { |u| u.reload.deleted? && u.deleted_at.present? }
      assert_not recent.reload.deleted?
    end

    def test_選択した90日経過済みユーザーだけを完全削除する
      sign_in users(:one)
      purgeable = [purgeable_user!, purgeable_user!]
      waiting = purgeable_user!
      waiting.update_columns(deleted_at: 89.days.ago)

      delete purge_selected_admin_users_path, params: { user_ids: [*purgeable.map(&:id), waiting.id] }
      assert_redirected_to admin_users_path
      assert_equal I18n.t('admin.users.purge_selected.success', count: 2, locale: :ja) +
                   I18n.t('admin.users.selected.skipped', count: 1, locale: :ja), flash[:notice]
      assert_empty User.where(id: purgeable.map(&:id))
      assert User.exists?(waiting.id)
    end

    def test_完全削除の途中で失敗すると全員が残る
      sign_in users(:one)
      first = purgeable_user!
      second = purgeable_user!
      portals = Portal.where(user_id: [first.id, second.id]).count

      failing_delete_of(second) do
        assert_raises(RuntimeError) do
          delete purge_selected_admin_users_path, params: { user_ids: [first.id, second.id] }
        end
      end

      assert_equal 2, User.where(id: [first.id, second.id]).count
      assert_equal portals, Portal.where(user_id: [first.id, second.id]).count
    end

    def test_1人の完全削除が途中で失敗すると紐づくデータも残る
      sign_in users(:one)
      u = purgeable_user!
      portals = Portal.where(user_id: u.id).count
      assert_operator portals, :>, 0

      failing_delete_of(u) do
        assert_raises(RuntimeError) { delete admin_user_path(u) }
      end

      assert User.exists?(u.id)
      assert_equal portals, Portal.where(user_id: u.id).count
    end

    def test_選択なしまたは対象者なしでは何も変更せず警告する
      sign_in users(:one)
      waiting = purgeable_user!
      waiting.update_columns(deleted_at: 89.days.ago)

      [{}, { user_ids: '1' }, { user_ids: [users(:one).id, waiting.id, 0] }].each do |params|
        SELECTED_ACTIONS.each do |verb, path, message|
          assert_no_changes -> { User.order(:id).pluck(:id, :deleted, :deleted_at) } do
            public_send(verb, public_send(path), params: params)
          end
          assert_redirected_to admin_users_path
          assert_equal I18n.t("admin.users.#{message}.none", locale: :ja), flash[:alert]
        end
      end
    end

    def test_選択したユーザーへの操作は管理者だけができる
      stale = inactive_user!
      purgeable = purgeable_user!
      params = { user_ids: [stale.id, purgeable.id] }

      SELECTED_ACTIONS.each do |verb, path, _|
        public_send(verb, public_send(path), params: params)
        assert_redirected_to new_user_session_path
      end

      sign_in users(:two)
      SELECTED_ACTIONS.each do |verb, path, _|
        public_send(verb, public_send(path), params: params)
        assert_response :not_found
      end

      assert_not stale.reload.deleted?
      assert User.exists?(purgeable.id)
    end

    def test_無効化日時の列は無効化済みの行だけに日時を示す
      sign_in users(:one)
      waiting = purgeable_user!
      waiting.update_columns(deleted_at: 89.days.ago)
      active = inactive_user!

      get admin_users_path
      assert_response :success
      assert_select 'table.admin-users__table thead th:nth-child(16)',
                    text: I18n.t('admin.users.index.col_deactivated_at', locale: :ja)
      assert_equal I18n.l(waiting.reload.deleted_at, format: :admin_datetime, locale: :ja), row_cells(waiting)[15]
      assert_equal '—', row_cells(active)[15]
    end

    def test_最終サインインの列は最新のサインインを示す
      sign_in users(:one)
      both = inactive_user!
      both.update_columns(current_sign_in_at: 1.day.ago, last_sign_in_at: 200.days.ago)
      previous_only = inactive_user!
      previous_only.update_columns(current_sign_in_at: nil, last_sign_in_at: 200.days.ago)

      get admin_users_path
      assert_response :success
      assert_equal I18n.l(both.reload.current_sign_in_at, format: :admin_datetime, locale: :ja), row_cells(both)[12]
      assert_equal I18n.l(previous_only.reload.last_sign_in_at, format: :admin_datetime, locale: :ja), row_cells(previous_only)[12]
    end

    private

    def row_cells(user)
      row = css_select('table.admin-users__table tbody tr').find { |tr| tr.text.include?(user.email) }
      row.css('td').map { |td| td.text.strip }
    end

    def inactive_user!
      User.create!(
        email: "admin-inactive-#{SecureRandom.hex(4)}@example.com",
        password: Devise.friendly_token[0, 20]
      ).tap { |user| Portal.where(user_id: user.id).update_all(updated_at: 91.days.ago, created_at: 91.days.ago) }
    end

    # Fails at the last step of purge!, after the associated rows are deleted.
    def failing_delete_of(user)
      failing_id = user.id
      User.define_method(:delete) do
        raise 'boom' if id == failing_id

        super()
      end
      yield
    ensure
      User.remove_method(:delete)
    end

    def purgeable_user!
      User.create!(
        email: "admin-purge-#{SecureRandom.hex(4)}@example.com",
        password: Devise.friendly_token[0, 20]
      ).tap { |user| user.update_columns(deleted: true, deleted_at: 91.days.ago) }
    end
  end
end
