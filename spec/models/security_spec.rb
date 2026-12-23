require "rails_helper"

RSpec.describe Security do
  it "strips and upcases the symbol so one security isn't stored twice" do
    expect(described_class.create!(symbol: " vfv ").symbol).to eq("VFV")
    expect(described_class.new(symbol: "VFV")).not_to be_valid
  end

  it "requires a symbol" do
    security = described_class.new(symbol: " ")

    expect(security).not_to be_valid
    expect(security.errors.full_messages).to include("Symbol can't be blank")
  end

  it "replays transactions in trade order, with same-day rows in insert order" do
    security = described_class.create!(symbol: "VFV")
    security.transactions.create!(kind: "sell", trade_date: Date.new(2025, 2, 1), quantity: 5, price_per_share: 12)
    security.transactions.create!(kind: "buy", trade_date: Date.new(2025, 1, 1), quantity: 5, price_per_share: 10)
    security.transactions.create!(kind: "buy", trade_date: Date.new(2025, 3, 1), quantity: 2, price_per_share: 10)
    security.transactions.create!(kind: "sell", trade_date: Date.new(2025, 3, 1), quantity: 2, price_per_share: 11)

    expect(security.acb_calculator.realized_gains.map(&:gain)).to eq([BigDecimal(10), BigDecimal(2)])
  end
end
