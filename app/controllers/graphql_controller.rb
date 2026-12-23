class GraphqlController < ApplicationController
  # API clients don't have the form's CSRF token. That's safe here because the schema has no mutations.
  skip_forgery_protection

  def execute
    render json: AcbTrackerSchema.execute(params[:query], operation_name: params[:operationName])
  end
end
