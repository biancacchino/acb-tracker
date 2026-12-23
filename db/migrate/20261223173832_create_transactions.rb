class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      # The composite index below covers lookups by security, so skip the default one.
      t.references :security, null: false, foreign_key: true, index: false
      t.string :kind, null: false
      t.date :trade_date, null: false
      # Shares can be fractional. For a split, this is the ratio (2 for a 2-for-1 split).
      t.decimal :quantity, precision: 20, scale: 8, null: false
      # Splits have no price, so this is only required for buys and sells (see the check below).
      t.decimal :price_per_share, precision: 20, scale: 6
      t.decimal :commission, precision: 20, scale: 6, null: false, default: 0
      t.timestamps

      t.index [:security_id, :trade_date]
      t.check_constraint "kind IN ('buy', 'sell', 'split')", name: "transactions_kind_valid"
      t.check_constraint "quantity > 0", name: "transactions_quantity_positive"
      t.check_constraint "(kind = 'split') = (price_per_share IS NULL)", name: "transactions_price_only_for_trades"
      t.check_constraint "price_per_share >= 0", name: "transactions_price_not_negative"
      t.check_constraint "commission >= 0", name: "transactions_commission_not_negative"
    end
  end
end
