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
end
