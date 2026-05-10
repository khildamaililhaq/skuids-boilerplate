class SalesMaintainArea < ApplicationRecord
  belongs_to :user, class_name: "SalesMaintain"
  belongs_to :area

  validates_presence_of :user_id, :area_id
  validates_uniqueness_of :area_id, scope: :user_id
end
