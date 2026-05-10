# Ensure test environment uses local database, not DATABASE_URL from .env
if Rails.env.test?
  ENV.delete("DATABASE_URL")
end
