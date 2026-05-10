class SalesDelivery < User
  belongs_to :tenant
  belongs_to :area

  def self.ransackable_attributes(auth_object = nil)
    %w[name username email phone_number created_at updated_at tenant_id area_id]
  end
end
