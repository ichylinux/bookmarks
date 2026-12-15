class AddUseBookmarkletToPreferences < ActiveRecord::Migration[8.1]
  def change
    add_column :preferences, :use_bookmarklet, :boolean, null: false, default: false
  end
end
