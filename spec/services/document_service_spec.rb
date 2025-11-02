require 'rails_helper'

RSpec.describe DocumentService, type: :service do
  let(:service) { described_class.new }
  let(:tenant_id) { "tenant_001" }

  describe '#index_document' do
    context 'with valid parameters' do
      let(:valid_params) do
        {
          title: "Test Document",
          content: "This is test content",
          tenant_id: tenant_id,
          metadata: { source: "test" }
        }
      end

      it 'creates a document successfully' do
        expect {
          service.index_document(valid_params)
        }.to change(Document, :count).by(1)
      end

      it 'returns success result' do
        result = service.index_document(valid_params)
        expect(result[:success]).to be true
        expect(result[:document]).to be_a(Document)
        expect(result[:message]).to eq("Document indexed successfully")
      end
    end

    context 'with invalid parameters' do
      let(:invalid_params) do
        {
          title: "",
          content: "",
          tenant_id: tenant_id
        }
      end

      it 'does not create a document' do
        expect {
          service.index_document(invalid_params)
        }.not_to change(Document, :count)
      end

      it 'returns failure result with errors' do
        result = service.index_document(invalid_params)
        expect(result[:success]).to be false
        expect(result[:errors]).to be_present
      end
    end
  end

  describe '#search_documents' do
    before do
      create(:document, title: "Ruby Programming", content: "Learn Ruby programming", tenant_id: tenant_id)
      create(:document, title: "Python Guide", content: "Python is great", tenant_id: tenant_id)
      create(:document, title: "JavaScript Basics", content: "JavaScript fundamentals", tenant_id: "other_tenant")
    end

    it 'finds documents by query' do
      result = service.search_documents("Ruby", tenant_id)
      expect(result[:success]).to be true
      expect(result[:count]).to eq(1)
      expect(result[:results].first[:title]).to include("Ruby")
    end

    it 'respects tenant isolation' do
      result = service.search_documents("JavaScript", tenant_id)
      expect(result[:count]).to eq(0)
    end

    it 'searches in both title and content' do
      result = service.search_documents("programming", tenant_id)
      expect(result[:count]).to eq(1)
    end

    it 'returns query metadata' do
      result = service.search_documents("Ruby", tenant_id)
      expect(result[:query]).to eq("Ruby")
      expect(result[:tenant_id]).to eq(tenant_id)
    end
  end

  describe '#get_document' do
    let!(:document) { create(:document, tenant_id: tenant_id) }

    context 'when document exists for tenant' do
      it 'returns the document' do
        result = service.get_document(document.id, tenant_id)
        expect(result[:success]).to be true
        expect(result[:document].id).to eq(document.id)
      end
    end

    context 'when document does not exist' do
      it 'returns failure result' do
        result = service.get_document(99999, tenant_id)
        expect(result[:success]).to be false
        expect(result[:error]).to eq("Document not found")
      end
    end

    context 'when document belongs to different tenant' do
      let(:other_tenant) { "tenant_002" }

      it 'returns failure result' do
        result = service.get_document(document.id, other_tenant)
        expect(result[:success]).to be false
        expect(result[:error]).to eq("Document not found")
      end
    end
  end

  describe '#delete_document' do
    let!(:document) { create(:document, tenant_id: tenant_id) }

    context 'when document exists for tenant' do
      it 'deletes the document' do
        expect {
          service.delete_document(document.id, tenant_id)
        }.to change(Document, :count).by(-1)
      end

      it 'returns success result' do
        result = service.delete_document(document.id, tenant_id)
        expect(result[:success]).to be true
        expect(result[:message]).to eq("Document deleted successfully")
      end
    end

    context 'when document does not exist' do
      it 'returns failure result' do
        result = service.delete_document(99999, tenant_id)
        expect(result[:success]).to be false
        expect(result[:error]).to eq("Document not found")
      end
    end

    context 'when document belongs to different tenant' do
      let(:other_tenant) { "tenant_002" }

      it 'does not delete the document' do
        expect {
          service.delete_document(document.id, other_tenant)
        }.not_to change(Document, :count)
      end

      it 'returns failure result' do
        result = service.delete_document(document.id, other_tenant)
        expect(result[:success]).to be false
      end
    end
  end
end
