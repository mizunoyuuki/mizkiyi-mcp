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

ActiveRecord::Schema[8.1].define(version: 2026_12_21_094500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "job_offers", force: :cascade do |t|
    t.string "title", null: false
    t.string "company_name", null: false
    t.text "description", default: "", null: false
    t.string "location", null: false
    t.string "employment_type", null: false
    t.string "salary_type", comment: "annual（年収）/ monthly（月額）/ hourly（時給）"
    t.integer "salary_min", comment: "給与の下限（円）。単位は salary_type による"
    t.integer "salary_max", comment: "給与の上限（円）。単位は salary_type による"
    t.datetime "published_at", null: false
    t.virtual "search_text", type: :text, as: "(((((((title)::text || ' '::text) || (company_name)::text) || ' '::text) || (location)::text) || ' '::text) || description)", stored: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_at"], name: "index_job_offers_on_published_at"
    t.index ["search_text"], name: "index_job_offers_on_search_text", opclass: :gin_trgm_ops, using: :gin
  end
end
