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

ActiveRecord::Schema[8.1].define(version: 2026_12_24_072355) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "application_contacts", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.bigint "contact_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["application_id", "contact_id", "role"], name: "idx_on_application_id_contact_id_role_b05f6bf6da", unique: true
    t.index ["contact_id"], name: "index_application_contacts_on_contact_id"
  end

  create_table "applications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "company_id"
    t.string "title"
    t.string "source_url", limit: 2048
    t.string "normalized_url", limit: 2048
    t.string "linkedin_url", limit: 2048
    t.string "official_url", limit: 2048
    t.text "description"
    t.string "status", default: "wishlist", null: false
    t.string "location_type"
    t.string "employment_type"
    t.string "source"
    t.date "applied_at"
    t.decimal "salary_min", precision: 12, scale: 2
    t.decimal "salary_max", precision: 12, scale: 2
    t.string "salary_currency", limit: 3
    t.string "salary_period"
    t.boolean "asked_referral", default: false, null: false
    t.boolean "reached_out", default: false, null: false
    t.text "notes"
    t.string "extraction_status"
    t.string "extraction_error"
    t.jsonb "user_edited_fields", default: [], null: false
    t.datetime "last_activity_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "description_pasted", default: false, null: false
    t.tsvector "searchable"
    t.index ["company_id"], name: "index_applications_on_company_id"
    t.index ["searchable"], name: "index_applications_on_searchable", using: :gin
    t.index ["user_id", "applied_at"], name: "index_applications_on_user_id_and_applied_at"
    t.index ["user_id", "last_activity_at"], name: "index_applications_on_user_id_and_last_activity_at"
    t.index ["user_id", "normalized_url"], name: "index_applications_on_user_id_and_normalized_url", unique: true, where: "(normalized_url IS NOT NULL)"
    t.index ["user_id", "status"], name: "index_applications_on_user_id_and_status"
  end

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

  create_table "exports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "format", null: false
    t.jsonb "filters", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.integer "row_count"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_exports_on_created_at"
    t.index ["user_id", "created_at"], name: "index_exports_on_user_id_and_created_at"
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

  create_table "interview_round_contacts", force: :cascade do |t|
    t.bigint "interview_round_id", null: false
    t.bigint "contact_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_interview_round_contacts_on_contact_id"
    t.index ["interview_round_id", "contact_id"], name: "idx_on_interview_round_id_contact_id_732a198dce", unique: true
  end

  create_table "interview_rounds", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.integer "position", limit: 2, null: false
    t.string "name"
    t.datetime "scheduled_at"
    t.string "interview_type"
    t.string "outcome", default: "pending", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["application_id", "position"], name: "index_interview_rounds_on_application_id_and_position"
    t.index ["scheduled_at"], name: "index_interview_rounds_on_scheduled_at"
  end

  create_table "llm_usages", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "application_id"
    t.string "model", null: false
    t.integer "input_tokens", default: 0, null: false
    t.integer "output_tokens", default: 0, null: false
    t.boolean "truncated", default: false, null: false
    t.boolean "success"
    t.string "error_code"
    t.datetime "created_at", null: false
    t.index ["application_id"], name: "index_llm_usages_on_application_id"
    t.index ["user_id", "created_at"], name: "index_llm_usages_on_user_id_and_created_at"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "status_changes", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.string "from_status"
    t.string "to_status", null: false
    t.datetime "changed_at", null: false
    t.index ["application_id", "changed_at"], name: "index_status_changes_on_application_id_and_changed_at"
    t.index ["to_status"], name: "index_status_changes_on_to_status"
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

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "application_contacts", "applications", on_delete: :cascade
  add_foreign_key "application_contacts", "contacts", on_delete: :cascade
  add_foreign_key "applications", "companies", on_delete: :nullify
  add_foreign_key "applications", "users"
  add_foreign_key "companies", "users"
  add_foreign_key "contacts", "companies", on_delete: :nullify
  add_foreign_key "contacts", "users"
  add_foreign_key "exports", "users"
  add_foreign_key "identities", "users"
  add_foreign_key "interview_round_contacts", "contacts", on_delete: :cascade
  add_foreign_key "interview_round_contacts", "interview_rounds", on_delete: :cascade
  add_foreign_key "interview_rounds", "applications", on_delete: :cascade
  add_foreign_key "llm_usages", "applications", on_delete: :nullify
  add_foreign_key "llm_usages", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "status_changes", "applications", on_delete: :cascade
end
