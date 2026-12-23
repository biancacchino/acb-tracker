class ImportsController < ApplicationController
  # ponytail: checked after Rails has received the upload. Set a body size limit in the web server if uploads get abused.
  MAX_FILE_SIZE = 1.megabyte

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

  def render_errors(*errors)
    @errors = errors
    render :new, status: :unprocessable_content
  end
end
