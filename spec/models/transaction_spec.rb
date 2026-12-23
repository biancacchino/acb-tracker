require "rails_helper"

RSpec.describe Transaction do
  let(:security) { Security.create!(symbol: "XEQT") }
  let(:valid_attributes) do
    { security:, kind: "buy", trade_date: Date.new(2026, 1, 5), quantity: "10", price_per_share: "30", commission: "0" }
  end

  # validate: false skips model validations, so these prove the database itself rejects bad rows.
  def insert(**overrides)
    described_class.new(valid_attributes.merge(overrides)).save!(validate: false)
  end

  it "saves a valid buy" do
    expect { insert }.to change(described_class, :count).by(1)
  end

  it "saves a split without a price" do
    expect { insert(kind: "split", quantity: "2", price_per_share: nil) }.to change(described_class, :count).by(1)
  end

  it "rejects a zero or negative quantity" do
    expect { insert(quantity: "0") }.to raise_error(ActiveRecord::CheckViolation, /quantity_positive/)
    expect { insert(quantity: "-1") }.to raise_error(ActiveRecord::CheckViolation, /quantity_positive/)
  end

  it "rejects missing required fields" do
    expect { insert(trade_date: nil) }.to raise_error(ActiveRecord::NotNullViolation)
    expect { insert(quantity: nil) }.to raise_error(ActiveRecord::NotNullViolation)
    expect { insert(security: nil) }.to raise_error(ActiveRecord::NotNullViolation)
  end

  it "requires a price for buys and sells, and no price for splits" do
    expect { insert(price_per_share: nil) }.to raise_error(ActiveRecord::CheckViolation, /price_only_for_trades/)
    expect { insert(kind: "split", price_per_share: "30") }.to raise_error(ActiveRecord::CheckViolation, /price_only_for_trades/)
  end

  it "rejects a negative commission" do
    expect { insert(commission: "-1") }.to raise_error(ActiveRecord::CheckViolation, /commission_not_negative/)
  end
end
