class SalesMaintain < User
  belongs_to :tenant
  has_many :sales_maintain_areas, foreign_key: :user_id, dependent: :destroy
  has_many :areas, through: :sales_maintain_areas

  def self.ransackable_attributes(auth_object = nil)
    %w[name username email phone_number created_at updated_at tenant_id]
  end

  # Display helper for areas in list/show views
  def area_names
    areas.pluck(:name).join(", ").presence || "-"
  end

  # Custom setter to handle area_ids assignment, ensuring user_id is set on join records
  def area_ids=(ids)
    # Remove blank values
    ids = ids.reject(&:blank?) if ids.is_a?(Array)

    # Clear existing associations
    sales_maintain_areas.clear

    # Create new associations with proper user_id
    Array(ids).each do |area_id|
      sales_maintain_areas.build(area_id: area_id)
    end
  end
end
