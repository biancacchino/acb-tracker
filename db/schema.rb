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

ActiveRecord::Schema[8.1].define(version: 2026_12_23_200001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "securities", force: :cascade do |t|
    t.string "symbol", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["symbol"], name: "index_securities_on_symbol", unique: true
    t.check_constraint "symbol::text <> ''::text", name: "securities_symbol_not_blank"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "security_id", null: false
    t.string "kind", null: false
    t.date "trade_date", null: false
    t.decimal "quantity", precision: 20, scale: 8
    t.decimal "price_per_share", precision: 20, scale: 6
    t.decimal "commission", precision: 20, scale: 6, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "split_from"
    t.integer "split_to"
    t.index ["security_id", "trade_date"], name: "index_transactions_on_security_id_and_trade_date"
    t.check_constraint "(kind::text = 'split'::text) = (price_per_share IS NULL)", name: "transactions_price_only_for_trades"
    t.check_constraint "(kind::text = 'split'::text) = (quantity IS NULL)", name: "transactions_quantity_only_for_trades"
    t.check_constraint "(kind::text = 'split'::text) = (split_from IS NOT NULL)", name: "transactions_split_from_only_for_splits"
    t.check_constraint "(kind::text = 'split'::text) = (split_to IS NOT NULL)", name: "transactions_split_to_only_for_splits"
    t.check_constraint "commission >= 0::numeric", name: "transactions_commission_not_negative"
    t.check_constraint "kind::text = ANY (ARRAY['buy'::character varying, 'sell'::character varying, 'split'::character varying]::text[])", name: "transactions_kind_valid"
    t.check_constraint "price_per_share >= 0::numeric", name: "transactions_price_not_negative"
    t.check_constraint "quantity > 0::numeric", name: "transactions_quantity_positive"
    t.check_constraint "split_from > 0 AND split_to > 0", name: "transactions_split_ratio_positive"
  end

  add_foreign_key "transactions", "securities"
end
