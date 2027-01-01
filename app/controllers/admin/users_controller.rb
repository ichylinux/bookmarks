# frozen_string_literal: true

module Admin
  class UsersController < BaseController
    before_action :set_user, only: %i[confirm_purge destroy]

    INACTIVE_ACTIVITY_FILTER = 'inactive_activity'

    def index
      scope = users_index_scope.order(:id)
      scope = scope.inactive_activity(User::INACTIVE_ACTIVITY_DAYS) if inactive_activity_filter?
      page = [params[:page].to_i, 1].max

      @filter = params[:filter].presence
      @users = scope.page(page)
      @deactivatable_ids = User.deactivatable.where(id: @users.map(&:id)).ids
    end

    def confirm_purge
      return redirect_to admin_users_path, alert: t('admin.users.purge.not_purgeable') unless @user.purgeable?
    end

    def destroy
      unless @user.purgeable?
        redirect_to admin_users_path, alert: t('admin.users.purge.not_purgeable')
        return
      end

      @user.transaction do
        @user.purge!
      end
      redirect_to admin_users_path, notice: t('admin.users.purge.success')
    rescue User::NotPurgeableError
      redirect_to admin_users_path, alert: t('admin.users.purge.not_purgeable')
    end

    def confirm_deactivate_selected
      load_selected_users(User.deactivatable, alert: t('admin.users.deactivate_selected.none'))
    end

    def deactivate_selected
      redirect_with_result(:deactivate_selected, User.deactivate_inactive!(selected_user_ids))
    end

    def confirm_purge_selected
      load_selected_users(User.purgeable, alert: t('admin.users.purge_selected.none'))
    end

    def purge_selected
      count = User.transaction do
        User.purge_selected!(selected_user_ids)
      end
      redirect_with_result(:purge_selected, count)
    end

    private

    def selected_user_ids
      Array(params.permit(user_ids: [])[:user_ids]).uniq
    end

    def load_selected_users(scope, alert:)
      @users = scope.where(id: selected_user_ids).order(:id).to_a
      return redirect_to admin_users_path, alert: alert if @users.empty?

      @skipped_count = selected_user_ids.size - @users.size
    end

    def redirect_with_result(action, count)
      return redirect_to admin_users_path, alert: t("admin.users.#{action}.none") if count.zero?

      skipped = selected_user_ids.size - count
      message = t("admin.users.#{action}.success", count: count)
      message += t('admin.users.selected.skipped', count: skipped) if skipped.positive?
      redirect_to admin_users_path, notice: message
    end

    def set_user
      @user = User.find(params[:id])
    end

    def users_index_scope
      User.select(
        'users.*',
        '(SELECT COUNT(*) FROM bookmarks WHERE bookmarks.user_id = users.id) AS bookmarks_count',
        '(SELECT COUNT(*) FROM feeds WHERE feeds.user_id = users.id) AS feeds_count',
        '(SELECT COUNT(*) FROM notes WHERE notes.user_id = users.id) AS notes_count',
        '(SELECT COUNT(*) FROM todos WHERE todos.user_id = users.id) AS todos_count',
        '(SELECT COUNT(*) FROM portals WHERE portals.user_id = users.id AND portals.deleted = false) AS portals_count',
        '(SELECT COUNT(*) FROM x_accounts WHERE x_accounts.user_id = users.id AND x_accounts.deleted = false) AS x_accounts_count',
        '(SELECT COUNT(*) FROM mastodon_accounts WHERE mastodon_accounts.user_id = users.id AND mastodon_accounts.deleted = false) AS mastodon_accounts_count'
      )
    end

    def inactive_activity_filter?
      params[:filter] == INACTIVE_ACTIVITY_FILTER
    end
  end
end
