class ValidateSplitConstraints < ActiveRecord::Migration[8.1]
  def change
    validate_check_constraint :transactions, name: "transactions_quantity_only_for_trades"
    validate_check_constraint :transactions, name: "transactions_split_from_only_for_splits"
    validate_check_constraint :transactions, name: "transactions_split_to_only_for_splits"
    validate_check_constraint :transactions, name: "transactions_split_ratio_positive"
  end
end
