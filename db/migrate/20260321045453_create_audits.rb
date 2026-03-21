class CreateAudits < ActiveRecord::Migration[8.1]
  def change
    create_table :audits do |t|
      t.string :domain, null: false
      t.string :dealer_name, null: false
      t.string :email, null: false
      t.string :status, null: false, default: "pending"
      t.integer :checked_count, default: 0
      t.integer :total_count, default: 0

      t.timestamps
    end

    add_index :audits, :domain
    add_index :audits, :status
  end
end
