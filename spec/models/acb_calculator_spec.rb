require "rails_helper"

RSpec.describe AcbCalculator do
  def buy(quantity, price, commission: "0")
    Transaction.new(kind: "buy", trade_date: Date.new(2026, 1, 5), quantity:, price_per_share: price, commission:)
  end

  def sell(quantity, price, commission: "0", trade_date: Date.new(2026, 6, 1))
    Transaction.new(kind: "sell", trade_date:, quantity:, price_per_share: price, commission:)
  end

  # A 2-for-1 split is split(from: 1, to: 2): every 1 share becomes 2.
  def split(from:, to:)
    Transaction.new(kind: "split", trade_date: Date.new(2026, 3, 1), split_from: from, split_to: to)
  end

  it "adds a buy's commission to the ACB" do
    result = described_class.new([buy("10", "50", commission: "9.99")])

    expect(result.quantity).to eq(BigDecimal(10))
    expect(result.total_acb).to eq(BigDecimal("509.99"))
    expect(result.acb_per_share).to eq(BigDecimal("50.999"))
  end

  it "averages multiple buys at different prices" do
    result = described_class.new([buy("100", "10"), buy("50", "16")])

    expect(result.quantity).to eq(BigDecimal(150))
    expect(result.total_acb).to eq(BigDecimal(1800))
    expect(result.acb_per_share).to eq(BigDecimal(12))
  end

  context "with a partial sell" do
    let(:transactions) { [buy("100", "10", commission: "10"), sell("40", "15", commission: "10")] }

    it "keeps the ACB per share the same" do
      result = described_class.new(transactions)

      expect(result.quantity).to eq(BigDecimal(60))
      expect(result.total_acb).to eq(BigDecimal(606))
      expect(result.acb_per_share).to eq(BigDecimal("10.1"))
    end

    it "records the gain net of commission" do
      gain = described_class.new(transactions).realized_gains.sole

      # Proceeds 40 * 15 = 600, minus commission 10, minus ACB 1010 * 40 / 100 = 404.
      expect(gain).to have_attributes(
        trade_date: Date.new(2026, 6, 1),
        proceeds: BigDecimal(600),
        commission: BigDecimal(10),
        acb: BigDecimal(404),
        gain: BigDecimal(186),
      )
    end

    it "records a loss as a negative gain" do
      gain = described_class.new([buy("10", "50"), sell("5", "40", commission: "5")]).realized_gains.sole

      expect(gain.gain).to eq(BigDecimal("-55"))
    end
  end

  it "resets the ACB to zero after selling everything" do
    result = described_class.new([buy("3", "10", commission: "1"), sell("3", "20")])

    expect(result.quantity).to be_zero
    expect(result.total_acb).to be_zero
    expect(result.acb_per_share).to be_zero
    expect(result.realized_gains.sole.gain).to eq(BigDecimal(29))
  end

  it "changes the quantity but not the total ACB on a split" do
    result = described_class.new([buy("100", "10"), split(from: 1, to: 2)])

    expect(result.quantity).to eq(BigDecimal(200))
    expect(result.total_acb).to eq(BigDecimal(1000))
    expect(result.acb_per_share).to eq(BigDecimal(5))
  end

  it "keeps a 1-for-3 reverse split exact" do
    result = described_class.new([buy("300", "10"), split(from: 3, to: 1)])

    expect(result.quantity).to eq(BigDecimal(100))
    expect(result.acb_per_share).to eq(BigDecimal(30))
  end

  it "raises when selling more than is held" do
    expect { described_class.new([buy("10", "10"), sell("11", "10")]) }.
      to raise_error(AcbCalculator::InsufficientSharesError, /sell 11.0 shares on 2026-06-01, but only 10.0 are held/)
  end
end
