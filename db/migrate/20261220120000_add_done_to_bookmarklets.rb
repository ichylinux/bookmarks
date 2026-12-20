class AddDoneToBookmarklets < ActiveRecord::Migration[8.1]
  def change
    add_column :bookmarklets, :done, :boolean, default: false, null: false
  end
end