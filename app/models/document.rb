class Document < ApplicationRecord
  validates :title, presence: true
  validates :content, presence: true
  validates :tenant_id, presence: true

  scope :by_tenant, ->(tenant_id) { where(tenant_id: tenant_id) }
end
