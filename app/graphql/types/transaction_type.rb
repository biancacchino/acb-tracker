module Types
  class TransactionType < GraphQL::Schema::Object
    field :kind, String, null: false, description: "buy, sell or split"
    field :trade_date, GraphQL::Types::ISO8601Date, null: false
    field :quantity, DecimalType, description: "Shares bought or sold. Null for a split."
    field :price_per_share, DecimalType, description: "Null for a split."
    field :commission, DecimalType, null: false
    field :split_from, Integer, description: "A 2-for-1 split is splitFrom 1, splitTo 2. Null unless kind is split."
    field :split_to, Integer
  end
end
