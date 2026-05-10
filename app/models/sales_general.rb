class SalesGeneral < User
  belongs_to :tenant

  FEATURES = %w[GeneralSales Reporting].freeze

  def self.ransackable_attributes(auth_object = nil)
    %w[name username email phone_number created_at updated_at tenant_id]
  end
end
