class Transaction < ApplicationRecord
  belongs_to :security

  # scopes: false because a `Transaction.split` scope would clash with ActiveRecord::Relation#split.
  # Use `where(kind: "split")` instead.
  enum :kind, { buy: "buy", sell: "sell", split: "split" }, validate: true, scopes: false

  # These mirror the DB check constraints, so a bad CSV row gets a readable message instead of a DB error.
  # numericality checks the raw input, so "abc" fails here instead of being cast to 0.
  validates :trade_date, presence: true
  validates :commission, numericality: { greater_than_or_equal_to: 0 }

  with_options unless: :split? do
    validates :quantity, numericality: { greater_than: 0 }
    validates :price_per_share, presence: true
    validates :price_per_share, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
    validates :split_from, :split_to, absence: true
  end

  with_options if: :split? do
    validates :split_from, :split_to, presence: true
    validates :split_from, :split_to, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
    validates :quantity, :price_per_share, absence: true
  end
end
