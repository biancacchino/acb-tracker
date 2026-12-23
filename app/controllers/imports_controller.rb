class ImportsController < ApplicationController
  # ponytail: checked after Rails has received the upload. Set a body size limit in the web server if uploads get abused.
  MAX_FILE_SIZE = 1.megabyte

  # Holdings, gains and GraphQL stay public. Only importing needs the password.
  before_action :require_upload_password, if: -> { Rails.configuration.x.upload_password }

  def new
  end

  def create
    file = params[:file]
    return render_errors("Choose a CSV file to upload") unless file.is_a?(ActionDispatch::Http::UploadedFile)
    return render_errors("The file is over 1 MB") if file.size > MAX_FILE_SIZE

    result = TransactionImporter.new(file.read).call
    if result.success?
      redirect_to holdings_path, notice: "Imported #{result.imported_count} transactions"
    else
      render_errors(*result.errors)
    end
  end

  private

  def require_upload_password
    # Compares in constant time, so response timing doesn't leak the password.
    http_basic_authenticate_or_request_with(
      name: "admin", password: Rails.configuration.x.upload_password, realm: "Import transactions",
    )
  end

  def render_errors(*errors)
    @errors = errors
    render :new, status: :unprocessable_content
  end
end
