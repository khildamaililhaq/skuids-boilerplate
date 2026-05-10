# frozen_string_literal: true

class ApiFailureApp < Devise::FailureApp
  def http_auth_body
    {
      status: "error",
      message: i18n_message
    }.to_json
  end

  def respond
    if request.format == :json
      self.status = 401
      self.content_type = "application/json"
      self.response_body = http_auth_body
    else
      super
    end
  end
end
