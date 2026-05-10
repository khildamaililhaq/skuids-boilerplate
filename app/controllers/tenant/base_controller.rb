class Tenant::BaseController < ApplicationController
  include UpdateResponseFormattable

  before_action :check_core_user_access
  before_action :authenticate_tenant_user!

  private

  def check_core_user_access
    if current_core_user
      render "errors/unauthorized", status: :unauthorized, layout: "application"
    end
  end
end
