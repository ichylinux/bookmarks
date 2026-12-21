class AddSkipTwoFactorOnOauthLoginToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :skip_two_factor_on_oauth_login, :boolean, default: false, null: false
  end
end