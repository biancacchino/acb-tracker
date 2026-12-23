class Security < ApplicationRecord
  has_many :transactions, dependent: :destroy

  # Runs before validation and on lookups like find_by(symbol: "vfv"), so CSV case and spacing don't matter.
  normalizes :symbol, with: ->(symbol) { symbol.strip.upcase }

  validates :symbol, presence: true, uniqueness: true
end
