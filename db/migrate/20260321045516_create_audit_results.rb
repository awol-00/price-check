class CreateAuditResults < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_results do |t|
      t.references :audit, null: false, foreign_key: true
      t.string :url
      t.string :vehicle_title
      t.string :status
      t.text :issues
      t.text :raw_content

      t.timestamps
    end
  end
end
