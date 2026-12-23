require "rails_helper"

RSpec.describe Transaction do
  let(:security) { Security.create!(symbol: "XEQT") }
  let(:valid_attributes) do
    { security:, kind: "buy", trade_date: Date.new(2026, 1, 5), quantity: "10", price_per_share: "30", commission: "0" }
  end
  let(:split_attributes) do
    { kind: "split", quantity: nil, price_per_share: nil, split_from: 1, split_to: 2 }
  end

  describe "database constraints" do
    # validate: false skips model validations, so these prove the database itself rejects bad rows.
    def insert(**overrides)
      described_class.new(valid_attributes.merge(overrides)).save!(validate: false)
    end

    it "saves a valid buy" do
      expect { insert }.to change(described_class, :count).by(1)
    end

    it "saves a split with a ratio and no quantity or price" do
      expect { insert(**split_attributes) }.to change(described_class, :count).by(1)
    end

    it "rejects a zero or negative quantity" do
      expect { insert(quantity: "0") }.to raise_error(ActiveRecord::CheckViolation, /quantity_positive/)
      expect { insert(quantity: "-1") }.to raise_error(ActiveRecord::CheckViolation, /quantity_positive/)
    end

    it "rejects missing required fields" do
      expect { insert(trade_date: nil) }.to raise_error(ActiveRecord::NotNullViolation)
      expect { insert(security: nil) }.to raise_error(ActiveRecord::NotNullViolation)
    end

    it "requires a quantity for buys and sells, and no quantity for splits" do
      expect { insert(quantity: nil) }.to raise_error(ActiveRecord::CheckViolation, /quantity_only_for_trades/)
      expect { insert(**split_attributes, quantity: "2") }.
        to raise_error(ActiveRecord::CheckViolation, /quantity_only_for_trades/)
    end

    it "requires a price for buys and sells, and no price for splits" do
      expect { insert(price_per_share: nil) }.to raise_error(ActiveRecord::CheckViolation, /price_only_for_trades/)
      expect { insert(**split_attributes, price_per_share: "30") }.
        to raise_error(ActiveRecord::CheckViolation, /price_only_for_trades/)
    end

    it "requires both split columns on splits only" do
      expect { insert(**split_attributes, split_from: nil) }.
        to raise_error(ActiveRecord::CheckViolation, /split_from_only_for_splits/)
      expect { insert(**split_attributes, split_to: nil) }.
        to raise_error(ActiveRecord::CheckViolation, /split_to_only_for_splits/)
      expect { insert(split_from: 1) }.to raise_error(ActiveRecord::CheckViolation, /split_from_only_for_splits/)
    end

    it "rejects a zero split ratio" do
      expect { insert(**split_attributes, split_from: 0) }.
        to raise_error(ActiveRecord::CheckViolation, /split_ratio_positive/)
    end

    it "rejects a negative commission" do
      expect { insert(commission: "-1") }.to raise_error(ActiveRecord::CheckViolation, /commission_not_negative/)
    end
  end

  describe "validations" do
    def errors_for(**overrides)
      transaction = described_class.new(valid_attributes.merge(overrides))
      transaction.validate
      transaction.errors.full_messages
    end

    it "accepts a valid buy and a valid split" do
      expect(errors_for).to be_empty
      expect(errors_for(**split_attributes)).to be_empty
    end

    it "rejects an unknown kind" do
      expect(errors_for(kind: "gift")).to include("Kind is not included in the list")
    end

    it "requires a trade date" do
      expect(errors_for(trade_date: nil)).to include("Trade date can't be blank")
    end

    it "rejects a non-numeric quantity instead of casting it to zero" do
      expect(errors_for(quantity: "abc")).to include("Quantity is not a number")
    end

    it "rejects a zero quantity and a negative price" do
      expect(errors_for(quantity: "0")).to include("Quantity must be greater than 0")
      expect(errors_for(price_per_share: "-1")).to include("Price per share must be greater than or equal to 0")
    end

    it "requires a price on a buy" do
      expect(errors_for(price_per_share: nil)).to include("Price per share can't be blank")
    end

    it "rejects a negative commission" do
      expect(errors_for(commission: "-1")).to include("Commission must be greater than or equal to 0")
    end

    it "rejects split columns on a buy" do
      expect(errors_for(split_from: 1, split_to: 2)).to include("Split from must be blank", "Split to must be blank")
    end

    it "requires whole, positive split columns on a split" do
      expect(errors_for(**split_attributes, split_from: nil)).to include("Split from can't be blank")
      expect(errors_for(**split_attributes, split_to: "1.5")).to include("Split to must be an integer")
      expect(errors_for(**split_attributes, split_from: "0")).to include("Split from must be greater than 0")
    end

    it "rejects a quantity or price on a split" do
      expect(errors_for(**split_attributes, quantity: "2", price_per_share: "1")).
        to include("Quantity must be blank", "Price per share must be blank")
    end
  end
end
