require "rails_helper"

RSpec.describe "GraphQL API", type: :request do
  def run_query(query)
    post graphql_path, params: { query: }, as: :json
    response.parsed_body
  end

  before { TransactionImporter.new(file_fixture("transactions.csv").read).call }

  it "lists securities with their transactions in trade order" do
    body = run_query("{ securities { symbol transactions { kind tradeDate quantity splitFrom splitTo } } }")

    vfv = body.dig("data", "securities").find { |security| security["symbol"] == "VFV" }
    expect(vfv["transactions"].pluck("kind")).to eq(%w[buy sell split])
    expect(vfv["transactions"].last).to include("tradeDate" => "2025-06-01", "quantity" => nil, "splitFrom" => 1, "splitTo" => 2)
  end

  it "returns holdings with money as exact decimal strings, not floats" do
    body = run_query("{ holdings { symbol quantity totalAcb acbPerShare } }")

    expect(body.dig("data", "holdings")).to eq([
      { "symbol" => "VFV", "quantity" => "120.0", "totalAcb" => "6005.994", "acbPerShare" => "50.04995" },
      { "symbol" => "XEQT", "quantity" => "100.0", "totalAcb" => "9000.0", "acbPerShare" => "90.0" },
    ])
  end

  it "returns realized gains grouped by tax year" do
    body = run_query("{ taxYears { year totalGain sales { symbol tradeDate quantity proceeds acb commission gain } } }")

    expect(body.dig("data", "taxYears")).to eq([
      {
        "year" => 2025,
        "totalGain" => "386.014",
        "sales" => [{
          "symbol" => "VFV", "tradeDate" => "2025-03-15", "quantity" => "40.0", "proceeds" => "4400.0",
          "acb" => "4003.996", "commission" => "9.99", "gain" => "386.014"
        }],
      },
    ])
  end

  it "has no mutations, so the API can't change data" do
    body = run_query('mutation { importTransactions(csv: "") }')

    expect(body["errors"].first["message"]).to eq("Schema is not configured for mutations")
  end
end
