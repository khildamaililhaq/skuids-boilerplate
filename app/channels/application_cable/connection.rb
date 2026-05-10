# frozen_string_literal: true

module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_tenant_user, :current_tenant

    def connect
      self.current_tenant_user = env["warden"]&.user(:tenant_user)
      reject_unauthorized_connection unless current_tenant_user

      self.current_tenant = current_tenant_user.tenant
    end
  end
end
