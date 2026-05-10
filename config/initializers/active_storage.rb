Rails.application.configure do
  config.after_initialize do
    ActiveStorage::Current.url_options = {
      host: Rails.application.config.active_storage.url_options&.dig(:host) || "localhost",
      port: Rails.application.config.active_storage.url_options&.dig(:port)
    }
  end
end
