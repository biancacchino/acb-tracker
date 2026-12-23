require "rails_helper"

RSpec.describe "Holdings", type: :request do
  it "says when there are no holdings" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No holdings yet")
  end

  it "shows quantity, total ACB and ACB per share for each security" do
    TransactionImporter.new(file_fixture("transactions.csv").read).call

    get holdings_path

    # VFV: buy 100 @ 100 + 9.99 = 10,009.99. Sell 40 keeps 60/100 of it = 6,005.994.
    # A 2-for-1 split makes 120 shares at 50.04995 each.
    expect(response.body).to match(%r{VFV</th>\s*<td[^>]*>120</td>\s*<td[^>]*>\$6,005\.99</td>\s*<td[^>]*>\$50\.05</td>})
    # XEQT: buy 300 @ 30 = 9,000. A 1-for-3 split makes exactly 100 shares at 90.
    expect(response.body).to match(%r{XEQT</th>\s*<td[^>]*>100</td>\s*<td[^>]*>\$9,000\.00</td>\s*<td[^>]*>\$90\.00</td>})
  end

  it "hides a security after it is fully sold" do
    TransactionImporter.new(<<~CSV).call
      #{TransactionImporter::HEADERS.join(",")}
      VFV,buy,2025-01-10,10,10,0,,
      VFV,sell,2025-02-10,10,12,0,,
    CSV

    get holdings_path

    expect(response.body).to include("No holdings yet")
  end
end
