class AddHiddenToMastodonAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :mastodon_accounts, :hidden, :boolean, default: false, null: false
  end
end
