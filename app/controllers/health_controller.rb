class HealthController < ApplicationController
  skip_before_action :verify_authenticity_token

  def show
    render json: {
      status: "ok",
      timestamp: Time.current,
      rails_env: Rails.env,
      database: database_status
    }, status: :ok
  rescue => e
    render json: {
      status: "error",
      message: e.message
    }, status: :service_unavailable
  end

  private

  def database_status
    ActiveRecord::Base.connection.execute("SELECT 1")
    "connected"
  rescue
    "disconnected"
  end
end
