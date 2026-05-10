# frozen_string_literal: true

# Base service class following SOLID principles
# All services should inherit from this class
# Uses dry-initializer for clean parameter definitions
class ApplicationService
  extend Dry::Initializer
  include Dry::Monads[:result]

  # Custom error for unauthorized access
  class UnauthorizedError < StandardError; end
  class ForbiddenError < StandardError; end
  class NotFoundError < StandardError; end
  class ValidationError < StandardError; end

  # Class method to call the service
  def self.call(**kwargs)
    new(**kwargs).call
  end

  # Instance method to be overridden by subclasses
  def call
    raise NotImplementedError, "#{self.class} must implement #call"
  end
end
