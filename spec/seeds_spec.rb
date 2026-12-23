require "rails_helper"

# Seeds run through the db:seed and db:prepare tasks.
RSpec.describe "db/seeds.rb", type: :task do
  def run_seeds = Rails.application.load_seed

  it "imports the sample portfolio once" do
    run_seeds
    run_seeds

    expect(Transaction.count).to eq(11)
  end

  it "covers a split, a loss and gains across several tax years" do
    run_seeds
    calculators = Security.order(:symbol).to_h { |security| [security.symbol, security.acb_calculator] }
    gains = calculators.values.flat_map(&:realized_gains)

    # SHOP: 2 shares split 1-for-10 into 20, then 10 sold.
    expect(calculators["SHOP"].quantity).to eq(BigDecimal(10))
    expect(calculators["ZAG"].quantity).to be_zero
    expect(gains.map { |gain| gain.trade_date.year }.uniq).to contain_exactly(2024, 2025)
    expect(gains.map(&:gain)).to include(be_negative)
  end
end
