require 'rails_helper'

RSpec.describe Api::V1::DocumentsController, type: :controller do
  let(:tenant_id) { "tenant_001" }

  describe 'POST #create' do
    context 'with valid parameters' do
      let(:valid_params) do
        {
          document: {
            title: "Test Document",
            content: "This is test content",
            tenant_id: tenant_id,
            metadata: { source: "api" }
          }
        }
      end

      it 'creates a new document' do
        expect {
          post :create, params: valid_params
        }.to change(Document, :count).by(1)
      end

      it 'returns created status' do
        post :create, params: valid_params
        expect(response).to have_http_status(:created)
      end

      it 'returns document details' do
        post :create, params: valid_params
        json_response = JSON.parse(response.body, symbolize_names: true)

        expect(json_response).to have_key(:id)
        expect(json_response[:title]).to eq("Test Document")
        expect(json_response[:tenant_id]).to eq(tenant_id)
        expect(json_response[:message]).to eq("Document indexed successfully")
      end
    end

    context 'with invalid parameters' do
      let(:invalid_params) do
        {
          document: {
            title: "",
            content: "",
            tenant_id: tenant_id
          }
        }
      end

      it 'does not create a document' do
        expect {
          post :create, params: invalid_params
        }.not_to change(Document, :count)
      end

      it 'returns unprocessable entity status' do
        post :create, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns error messages' do
        post :create, params: invalid_params
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response).to have_key(:errors)
      end
    end

    context 'without tenant_id' do
      let(:params_without_tenant) do
        {
          document: {
            title: "Test",
            content: "Content"
          }
        }
      end

      it 'returns bad request status' do
        post :create, params: params_without_tenant
        expect(response).to have_http_status(:bad_request)
      end

      it 'returns error message' do
        post :create, params: params_without_tenant
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:error]).to eq("Tenant ID is required")
      end
    end
  end

  describe 'GET #show' do
    let!(:document) { create(:document, tenant_id: tenant_id) }

    context 'when document exists for tenant' do
      it 'returns success status' do
        get :show, params: { id: document.id, tenant_id: tenant_id }
        expect(response).to have_http_status(:ok)
      end

      it 'returns the document' do
        get :show, params: { id: document.id, tenant_id: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        expect(json_response[:id]).to eq(document.id)
        expect(json_response[:title]).to eq(document.title)
        expect(json_response[:tenant_id]).to eq(tenant_id)
      end
    end

    context 'when document does not exist' do
      it 'returns not found status' do
        get :show, params: { id: 99999, tenant_id: tenant_id }
        expect(response).to have_http_status(:not_found)
      end

      it 'returns error message' do
        get :show, params: { id: 99999, tenant_id: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:error]).to eq("Document not found")
      end
    end

    context 'when accessing document from different tenant' do
      let(:other_tenant) { "tenant_002" }

      it 'returns not found status' do
        get :show, params: { id: document.id, tenant_id: other_tenant }
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'without tenant_id' do
      it 'returns bad request status' do
        get :show, params: { id: document.id }
        expect(response).to have_http_status(:bad_request)
      end
    end
  end

  describe 'DELETE #destroy' do
    let!(:document) { create(:document, tenant_id: tenant_id) }

    context 'when document exists for tenant' do
      it 'deletes the document' do
        expect {
          delete :destroy, params: { id: document.id, tenant_id: tenant_id }
        }.to change(Document, :count).by(-1)
      end

      it 'returns success status' do
        delete :destroy, params: { id: document.id, tenant_id: tenant_id }
        expect(response).to have_http_status(:ok)
      end

      it 'returns success message' do
        delete :destroy, params: { id: document.id, tenant_id: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:message]).to eq("Document deleted successfully")
      end
    end

    context 'when document does not exist' do
      it 'returns not found status' do
        delete :destroy, params: { id: 99999, tenant_id: tenant_id }
        expect(response).to have_http_status(:not_found)
      end

      it 'returns error message' do
        delete :destroy, params: { id: 99999, tenant_id: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:error]).to eq("Document not found")
      end
    end

    context 'when accessing document from different tenant' do
      let(:other_tenant) { "tenant_002" }

      it 'does not delete the document' do
        expect {
          delete :destroy, params: { id: document.id, tenant_id: other_tenant }
        }.not_to change(Document, :count)
      end

      it 'returns not found status' do
        delete :destroy, params: { id: document.id, tenant_id: other_tenant }
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'without tenant_id' do
      it 'returns bad request status' do
        delete :destroy, params: { id: document.id }
        expect(response).to have_http_status(:bad_request)
      end
    end
  end
end
