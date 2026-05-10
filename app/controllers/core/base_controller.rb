class Core::BaseController < ApplicationController
  include UpdateResponseFormattable

  before_action :check_tenant_user_access
  before_action :authenticate_core_user!

  private

  def check_tenant_user_access
    if current_tenant_user
      render "errors/unauthorized", status: :unauthorized, layout: "application"
    end
  end
end
