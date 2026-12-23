class Transaction < ApplicationRecord
  belongs_to :security

  # scopes: false because a `Transaction.split` scope would clash with ActiveRecord::Relation#split.
  # Use `where(kind: "split")` instead.
  enum :kind, { buy: "buy", sell: "sell", split: "split" }, validate: true, scopes: false
end
