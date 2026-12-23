require "rails_helper"

RSpec.describe "Gains", type: :request do
  def import(rows)
    result = TransactionImporter.new("#{TransactionImporter::HEADERS.join(",")}\n#{rows}").call
    raise result.errors.inspect unless result.success?
  end

  it "says when nothing has been sold" do
    get gains_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No sales yet")
  end

  it "shows each sale's proceeds, ACB, commission and gain" do
    TransactionImporter.new(file_fixture("transactions.csv").read).call

    get gains_path

    # Sell 40 VFV @ 110: proceeds 4,400, ACB 10,009.99 * 40 / 100 = 4,003.996, gain 4,400 - 9.99 - 4,003.996 = 386.014.
    expect(response.body).to match(
      %r{2025-03-15</td>\s*<td[^>]*>VFV</td>\s*<td[^>]*>40</td>\s*<td[^>]*>\$4,400\.00</td>\s*<td[^>]*>\$4,004\.00</td>\s*<td[^>]*>\$9\.99</td>\s*<td[^>]*>\$386\.01</td>},
    )
  end

  it "groups sales by the calendar year of the trade date, newest year first, with a total per year" do
    import(<<~CSV)
      VFV,buy,2024-01-10,30,10,0,,
      VFV,sell,2024-12-31,10,15,0,,
      VFV,sell,2025-01-02,10,8,0,,
      XEQT,buy,2024-02-01,10,20,0,,
      XEQT,sell,2024-06-01,5,30,0,,
    CSV

    get gains_path

    body = response.body
    expect(body.index("Tax year 2025")).to be < body.index("Tax year 2024")
    # 2025: VFV 80 - 100 = -20. 2024: VFV 150 - 100 = 50, plus XEQT 150 - 100 = 50.
    expect(body).to match(%r{Tax year 2025.*?Total gain <strong[^>]*>-\$20\.00}m)
    expect(body).to match(%r{Tax year 2024.*?Total gain <strong[^>]*>\$100\.00}m)
  end
end
