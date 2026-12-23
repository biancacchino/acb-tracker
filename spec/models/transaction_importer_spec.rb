require "rails_helper"

RSpec.describe TransactionImporter do
  let(:header) { "symbol,kind,trade_date,quantity,price_per_share,commission,split_from,split_to\n" }

  def import(rows)
    described_class.new(header + rows).call
  end

  context "with the sample file" do
    subject(:result) { described_class.new(file_fixture("transactions.csv").read).call }

    it "imports every row" do
      expect(result).to have_attributes(success?: true, imported_count: 5, errors: [])
      expect(Security.order(:symbol).pluck(:symbol)).to eq(%w[VFV XEQT])
    end

    it "stores exact decimal values and treats a blank commission as zero" do
      result
      buy = Transaction.find_by!(kind: "buy", security: Security.find_by!(symbol: "XEQT"))

      expect(buy).to have_attributes(quantity: BigDecimal(300), price_per_share: BigDecimal(30), commission: 0)
    end

    it "stores the split ratio" do
      result
      split = Transaction.find_by!(kind: "split", security: Security.find_by!(symbol: "XEQT"))

      expect(split).to have_attributes(split_from: 3, split_to: 1, quantity: nil, price_per_share: nil)
    end
  end

  it "normalizes lowercase symbols and surrounding spaces" do
    import(" vfv , buy ,2025-01-10,1,10,0,,\n")

    expect(Security.sole.symbol).to eq("VFV")
  end

  it "imports a file that starts with a byte order mark" do
    result = described_class.new("﻿#{header}VFV,buy,2025-01-10,1,10,0,,\n").call

    expect(result.imported_count).to eq(1)
  end

  it "accepts binary input from an upload" do
    result = described_class.new("#{header}VFV,buy,2025-01-10,1,10,0,,\n".b).call

    expect(result.imported_count).to eq(1)
  end

  describe "file-level errors" do
    it "rejects missing and unexpected columns" do
      result = described_class.new("symbol,kind,date\nVFV,buy,2025-01-10\n").call

      expect(result.errors).to contain_exactly(
        "Missing columns: trade_date, quantity, price_per_share, commission, split_from, split_to",
        "Unexpected columns: date",
      )
    end

    it "rejects a file with only a header" do
      expect(import("").errors).to eq(["The file has no transactions"])
    end

    it "rejects an empty file" do
      expect(described_class.new("").call.errors).to eq(["The file has no transactions"])
    end

    it "rejects malformed CSV" do
      expect(import("VFV,\"buy,2025-01-10\n").errors.sole).to start_with("The file isn't valid CSV")
    end

    it "rejects text that isn't UTF-8" do
      expect(described_class.new("#{header}VFV,buy,2025-01-10,1,\xFF,0,,\n".b).call.errors).
        to eq(["The file isn't valid UTF-8 text"])
    end
  end

  describe "row errors" do
    it "reports every bad row with its line number and saves nothing" do
      result = described_class.new(file_fixture("invalid_transactions.csv").read).call

      expect(result).to have_attributes(success?: false, imported_count: 0)
      expect(result.errors).to eq([
        "Line 3: Trade date must be a real date in YYYY-MM-DD format",
        "Line 4: Quantity is not a number",
      ])
      expect(Transaction.count).to eq(0)
      expect(Security.count).to eq(0)
    end

    it "rejects an impossible date" do
      expect(import("VFV,buy,2025-02-30,1,10,0,,\n").errors).
        to eq(["Line 2: Trade date must be a real date in YYYY-MM-DD format"])
    end

    it "rejects a blank symbol" do
      expect(import(",buy,2025-01-10,1,10,0,,\n").errors).to eq(["Line 2: Symbol can't be blank"])
    end

    it "rejects a split with a quantity" do
      expect(import("VFV,split,2025-01-10,2,,,1,2\n").errors).to eq(["Line 2: Quantity must be blank"])
    end
  end

  describe "oversells" do
    it "rolls back the whole file when a sell is bigger than the holding" do
      result = import("VFV,buy,2025-01-10,10,10,0,,\nVFV,sell,2025-02-10,11,10,0,,\n")

      expect(result.errors).to eq(["VFV: tried to sell 11.0 shares on 2025-02-10, but only 10.0 are held"])
      expect(Transaction.count).to eq(0)
    end

    it "checks new sells against transactions imported earlier" do
      import("VFV,buy,2025-01-10,10,10,0,,\n")

      result = import("VFV,sell,2025-02-10,11,10,0,,\n")

      expect(result.errors.sole).to start_with("VFV: tried to sell 11.0 shares")
      expect(Transaction.count).to eq(1)
    end

    it "applies same-day rows in file order" do
      result = import("VFV,buy,2025-01-10,10,10,0,,\nVFV,sell,2025-01-10,10,12,0,,\n")

      expect(result).to be_success
    end
  end
end
