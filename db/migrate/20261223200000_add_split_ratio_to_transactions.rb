class AddSplitRatioToTransactions < ActiveRecord::Migration[8.1]
  # A split used to store its ratio in quantity, which can't hold 1-for-3 exactly (0.33333333).
  # Two integers can: 1-for-3 is split_from 3, split_to 1.
  def change
    add_column :transactions, :split_from, :integer
    add_column :transactions, :split_to, :integer
    change_column_null :transactions, :quantity, true

    # Added unvalidated so this migration never scans the table under a lock.
    # ValidateSplitConstraints validates them in a separate step.
    add_check_constraint :transactions, "(kind = 'split') = (quantity IS NULL)",
      name: "transactions_quantity_only_for_trades", validate: false
    add_check_constraint :transactions, "(kind = 'split') = (split_from IS NOT NULL)",
      name: "transactions_split_from_only_for_splits", validate: false
    add_check_constraint :transactions, "(kind = 'split') = (split_to IS NOT NULL)",
      name: "transactions_split_to_only_for_splits", validate: false
    add_check_constraint :transactions, "split_from > 0 AND split_to > 0",
      name: "transactions_split_ratio_positive", validate: false
  end
end
