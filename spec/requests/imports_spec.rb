require "rails_helper"

RSpec.describe "Imports", type: :request do
  def upload(fixture_name)
    post import_path, params: { file: fixture_file_upload(fixture_name, "text/csv") }
  end

  it "shows the upload form" do
    get new_import_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("symbol,kind,trade_date,quantity,price_per_share,commission,split_from,split_to")
  end

  it "imports a valid file and redirects to holdings" do
    expect { upload("transactions.csv") }.to change(Transaction, :count).by(5)

    expect(response).to redirect_to(holdings_path)
    follow_redirect!
    expect(response.body).to include("Imported 5 transactions")
  end

  it "saves nothing and lists line errors for an invalid file" do
    expect { upload("invalid_transactions.csv") }.not_to change(Transaction, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Nothing was imported").
      and include("Line 3: Trade date must be a real date in YYYY-MM-DD format").
      and include("Line 4: Quantity is not a number")
  end

  it "asks for a file when none is sent" do
    post import_path

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Choose a CSV file to upload")
  end

  it "rejects a file over 1 MB before reading it" do
    stub_const("ImportsController::MAX_FILE_SIZE", 10)

    expect { upload("transactions.csv") }.not_to change(Transaction, :count)
    expect(response.body).to include("The file is over 1 MB")
  end
end
