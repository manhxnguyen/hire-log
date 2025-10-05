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

ActiveRecord::Schema[8.0].define(version: 2025_10_05_032600) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "applications", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "status", default: "saved", null: false
    t.string "hr_name"
    t.string "hr_linkedin"
    t.boolean "asked_referral", default: false
    t.string "referral_name"
    t.string "referral_linkedin"
    t.text "notes"
    t.datetime "applied_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["applied_at"], name: "index_applications_on_applied_at"
    t.index ["job_id"], name: "index_applications_on_job_id"
    t.index ["status"], name: "index_applications_on_status"
  end

  create_table "companies", force: :cascade do |t|
    t.string "name", null: false
    t.string "website"
    t.text "notes"
    t.integer "rating"
    t.string "location"
    t.string "company_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_type"], name: "index_companies_on_company_type"
    t.index ["name"], name: "index_companies_on_name"
  end

  create_table "interview_rounds", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.string "round_name", null: false
    t.datetime "interview_date"
    t.string "interviewers"
    t.string "interview_type"
    t.text "notes"
    t.text "feedback"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["application_id"], name: "index_interview_rounds_on_application_id"
    t.index ["interview_date"], name: "index_interview_rounds_on_interview_date"
    t.index ["interview_type"], name: "index_interview_rounds_on_interview_type"
  end

  create_table "jobs", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "job_id"
    t.string "job_title", null: false
    t.text "job_description"
    t.string "jd_linkedin_link"
    t.string "jd_official_link"
    t.string "location_type"
    t.string "employment_type"
    t.decimal "salary_min", precision: 12, scale: 2
    t.decimal "salary_max", precision: 12, scale: 2
    t.string "salary_currency", default: "USD"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id", "job_id"], name: "index_jobs_on_company_id_and_job_id", unique: true, where: "(job_id IS NOT NULL)"
    t.index ["company_id"], name: "index_jobs_on_company_id"
    t.index ["employment_type"], name: "index_jobs_on_employment_type"
    t.index ["job_id"], name: "index_jobs_on_job_id"
    t.index ["job_title"], name: "index_jobs_on_job_title"
    t.index ["location_type"], name: "index_jobs_on_location_type"
  end

  add_foreign_key "applications", "jobs"
  add_foreign_key "interview_rounds", "applications"
  add_foreign_key "jobs", "companies"
end
