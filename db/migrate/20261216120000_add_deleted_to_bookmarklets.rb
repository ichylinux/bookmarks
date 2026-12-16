class AddDeletedToBookmarklets < ActiveRecord::Migration[8.1]
  def change
    add_column :bookmarklets, :deleted, :boolean, default: false, null: false
  end
end