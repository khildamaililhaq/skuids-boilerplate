class Area < ApplicationRecord
  has_paper_trail

  belongs_to :tenant

  has_many :sales_maintain_areas, dependent: :destroy
  has_many :sales_maintains, through: :sales_maintain_areas, foreign_key: :user_id, class_name: "SalesMaintain"

  validates_presence_of :name

  def self.ransackable_attributes(auth_object = nil)
    [ "name", "created_at", "id", "description", "tenant_id", "is_active" ]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[tenant]
  end
end
