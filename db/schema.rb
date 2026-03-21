# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_03_21_045516) do
  create_table "audit_results", force: :cascade do |t|
    t.integer "audit_id", null: false
    t.datetime "created_at", null: false
    t.text "issues"
    t.text "raw_content"
    t.string "status"
    t.datetime "updated_at", null: false
    t.string "url"
    t.string "vehicle_title"
    t.index ["audit_id"], name: "index_audit_results_on_audit_id"
  end

  create_table "audits", force: :cascade do |t|
    t.integer "checked_count", default: 0
    t.datetime "created_at", null: false
    t.string "dealer_name", null: false
    t.string "domain", null: false
    t.string "email", null: false
    t.string "status", default: "pending", null: false
    t.integer "total_count", default: 0
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_audits_on_domain"
    t.index ["status"], name: "index_audits_on_status"
  end

  add_foreign_key "audit_results", "audits"
end
