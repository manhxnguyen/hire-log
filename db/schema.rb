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

ActiveRecord::Schema[8.1].define(version: 2026_12_24_044717) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "companies", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "normalized_name", null: false
    t.string "website", limit: 2048
    t.string "domain"
    t.string "location"
    t.string "company_type"
    t.integer "rating", limit: 2
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "domain"], name: "index_companies_on_user_id_and_domain"
    t.index ["user_id", "normalized_name"], name: "index_companies_on_user_id_and_normalized_name", unique: true
    t.check_constraint "rating >= 1 AND rating <= 5", name: "companies_rating_range"
  end

  create_table "contacts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "company_id"
    t.string "name", null: false
    t.string "linkedin_url", limit: 2048
    t.string "email"
    t.string "role", default: "other", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_contacts_on_company_id"
    t.index ["user_id", "name"], name: "index_contacts_on_user_id_and_name"
  end

  create_table "identities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "uid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_identities_on_provider_and_uid", unique: true
    t.index ["user_id", "provider"], name: "index_identities_on_user_id_and_provider", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "password_set", default: true, null: false
    t.string "name"
    t.string "locale"
    t.string "theme", default: "system", null: false
    t.string "time_zone", default: "Etc/UTC", null: false
    t.text "anthropic_api_key"
    t.integer "llm_daily_limit", default: 50, null: false
    t.datetime "api_key_validated_at"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "companies", "users"
  add_foreign_key "contacts", "companies", on_delete: :nullify
  add_foreign_key "contacts", "users"
  add_foreign_key "identities", "users"
  add_foreign_key "sessions", "users"
end
