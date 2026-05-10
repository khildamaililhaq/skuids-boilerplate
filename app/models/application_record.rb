class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  scope :active, -> { where(is_active: true) }
end
