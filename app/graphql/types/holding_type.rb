module Types
  class HoldingType < GraphQL::Schema::Object
    field :symbol, String, null: false
    field :quantity, DecimalType, null: false
    field :total_acb, DecimalType, null: false
    field :acb_per_share, DecimalType, null: false
  end
end
