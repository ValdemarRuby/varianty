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

ActiveRecord::Schema[7.1].define(version: 2026_12_24_160001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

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

  create_table "answers", force: :cascade do |t|
    t.bigint "round_id", null: false
    t.bigint "user_id"
    t.text "text", null: false
    t.string "kind", default: "player", null: false
    t.integer "position"
    t.integer "submitted_ms"
    t.boolean "matched_truth", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["round_id"], name: "index_answers_on_round_id"
    t.index ["user_id"], name: "index_answers_on_user_id"
  end

  create_table "game_players", force: :cascade do |t|
    t.bigint "game_id", null: false
    t.bigint "user_id", null: false
    t.integer "score", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id", "user_id"], name: "index_game_players_on_game_id_and_user_id", unique: true
    t.index ["game_id"], name: "index_game_players_on_game_id"
    t.index ["user_id"], name: "index_game_players_on_user_id"
  end

  create_table "games", force: :cascade do |t|
    t.string "code", null: false
    t.string "status", default: "lobby", null: false
    t.bigint "host_id", null: false
    t.integer "current_round_number", default: 0, null: false
    t.integer "answer_seconds", default: 30, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "voting_seconds", default: 45, null: false
    t.string "category"
    t.index ["code"], name: "index_games_on_code", unique: true
    t.index ["host_id"], name: "index_games_on_host_id"
  end

  create_table "questions", force: :cascade do |t|
    t.text "prompt", null: false
    t.text "correct_answer", null: false
    t.string "category", default: "general", null: false
    t.bigint "game_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "wrong_answer"
    t.integer "position"
    t.index ["game_id"], name: "index_questions_on_game_id"
  end

  create_table "rounds", force: :cascade do |t|
    t.bigint "game_id", null: false
    t.bigint "question_id", null: false
    t.integer "number", null: false
    t.string "phase", default: "reading", null: false
    t.datetime "phase_started_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "reveal_step", default: 0, null: false
    t.index ["game_id", "number"], name: "index_rounds_on_game_id_and_number", unique: true
    t.index ["game_id"], name: "index_rounds_on_game_id"
    t.index ["question_id"], name: "index_rounds_on_question_id"
  end

  create_table "selfies", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "content_type", null: false
    t.binary "data", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_selfies_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "normalized_name", null: false
    t.index ["normalized_name"], name: "index_users_on_normalized_name", unique: true
  end

  create_table "votes", force: :cascade do |t|
    t.bigint "round_id", null: false
    t.bigint "user_id", null: false
    t.bigint "answer_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["answer_id"], name: "index_votes_on_answer_id"
    t.index ["round_id", "user_id"], name: "index_votes_on_round_id_and_user_id", unique: true
    t.index ["round_id"], name: "index_votes_on_round_id"
    t.index ["user_id"], name: "index_votes_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "answers", "rounds"
  add_foreign_key "answers", "users"
  add_foreign_key "game_players", "games"
  add_foreign_key "game_players", "users"
  add_foreign_key "games", "users", column: "host_id"
  add_foreign_key "questions", "games"
  add_foreign_key "rounds", "games"
  add_foreign_key "rounds", "questions"
  add_foreign_key "selfies", "users", on_delete: :cascade
  add_foreign_key "votes", "answers"
  add_foreign_key "votes", "rounds"
  add_foreign_key "votes", "users"
end
