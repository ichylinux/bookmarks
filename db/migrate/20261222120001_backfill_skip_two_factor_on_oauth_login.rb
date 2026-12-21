class BackfillSkipTwoFactorOnOauthLogin < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE users
      SET skip_two_factor_on_oauth_login = TRUE
      WHERE otp_required_for_login = TRUE
        AND id IN (SELECT DISTINCT user_id FROM oauth_identities)
    SQL
  end

  def down
    execute 'UPDATE users SET skip_two_factor_on_oauth_login = FALSE'
  end
end