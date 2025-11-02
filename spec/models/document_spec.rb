require 'rails_helper'

RSpec.describe Document, type: :model do
  describe 'validations' do
    it 'is valid with valid attributes' do
      document = build(:document)
      expect(document).to be_valid
    end

    it 'is invalid without a title' do
      document = build(:document, title: nil)
      expect(document).not_to be_valid
      expect(document.errors[:title]).to include("can't be blank")
    end

    it 'is invalid without content' do
      document = build(:document, content: nil)
      expect(document).not_to be_valid
      expect(document.errors[:content]).to include("can't be blank")
    end

    it 'is invalid without a tenant_id' do
      document = build(:document, tenant_id: nil)
      expect(document).not_to be_valid
      expect(document.errors[:tenant_id]).to include("can't be blank")
    end
  end

  describe 'scopes' do
    let(:tenant1) { "tenant_001" }
    let(:tenant2) { "tenant_002" }

    before do
      create_list(:document, 3, tenant_id: tenant1)
      create_list(:document, 2, tenant_id: tenant2)
    end

    it 'returns documents for a specific tenant' do
      results = Document.by_tenant(tenant1)
      expect(results.count).to eq(3)
      expect(results.pluck(:tenant_id).uniq).to eq([tenant1])
    end

    it 'does not return documents from other tenants' do
      results = Document.by_tenant(tenant1)
      expect(results.where(tenant_id: tenant2).count).to eq(0)
    end
  end
end
