class CreateBookmarklets < ActiveRecord::Migration[8.1]
  def change
    create_table :bookmarklets do |t|
      t.bigint :user_id, null: false
      t.string :title, null: false
      t.string :url, null: false, limit: 2083
      t.timestamps
    end

    # utf8mb4: bigint user_id (8) + url prefix must stay within InnoDB 3072-byte limit
    # (same constraint as visited_links → url: 766).
    add_index :bookmarklets, %i[user_id url], unique: true, length: { url: 766 },
              name: 'index_bookmarklets_on_user_id_and_url'
    add_foreign_key :bookmarklets, :users, on_delete: :cascade
  end
end
