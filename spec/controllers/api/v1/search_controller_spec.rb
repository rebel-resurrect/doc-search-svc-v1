require 'rails_helper'

RSpec.describe Api::V1::SearchController, type: :controller do
  let(:tenant_id) { "tenant_001" }

  before do
    create(:document, title: "Ruby Programming Guide", content: "Learn Ruby programming", tenant_id: tenant_id)
    create(:document, title: "Rails Tutorial", content: "Ruby on Rails framework", tenant_id: tenant_id)
    create(:document, title: "Python Basics", content: "Python programming language", tenant_id: "tenant_002")
  end

  describe 'GET #index' do
    context 'with valid query and tenant' do
      it 'returns success status' do
        get :index, params: { q: "Ruby", tenant: tenant_id }
        expect(response).to have_http_status(:ok)
      end

      it 'returns search results' do
        get :index, params: { q: "Ruby", tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        expect(json_response[:count]).to eq(2)
        expect(json_response[:query]).to eq("Ruby")
        expect(json_response[:tenant_id]).to eq(tenant_id)
        expect(json_response[:results]).to be_an(Array)
      end

      it 'respects tenant isolation' do
        get :index, params: { q: "Python", tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        expect(json_response[:count]).to eq(0)
      end

      it 'returns formatted results' do
        get :index, params: { q: "Ruby", tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        result = json_response[:results].first
        expect(result).to have_key(:id)
        expect(result).to have_key(:title)
        expect(result).to have_key(:content)
        expect(result).to have_key(:tenant_id)
        expect(result).to have_key(:created_at)
      end

      it 'truncates content in results' do
        long_content = "a" * 300
        create(:document, title: "Long Document", content: long_content, tenant_id: tenant_id)

        get :index, params: { q: "Long", tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        result = json_response[:results].first
        expect(result[:content].length).to be <= 203 # 200 + "..."
      end
    end

    context 'without query parameter' do
      it 'returns bad request status' do
        get :index, params: { tenant: tenant_id }
        expect(response).to have_http_status(:bad_request)
      end

      it 'returns error message' do
        get :index, params: { tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:error]).to eq("Query parameter 'q' is required")
      end
    end

    context 'without tenant parameter' do
      it 'returns bad request status' do
        get :index, params: { q: "Ruby" }
        expect(response).to have_http_status(:bad_request)
      end

      it 'returns error message' do
        get :index, params: { q: "Ruby" }
        json_response = JSON.parse(response.body, symbolize_names: true)
        expect(json_response[:error]).to eq("Tenant parameter 'tenant' is required")
      end
    end

    context 'with empty query' do
      it 'returns bad request status' do
        get :index, params: { q: "", tenant: tenant_id }
        expect(response).to have_http_status(:bad_request)
      end
    end

    context 'with no matching results' do
      it 'returns empty results' do
        get :index, params: { q: "NonExistentTerm", tenant: tenant_id }
        json_response = JSON.parse(response.body, symbolize_names: true)

        expect(json_response[:count]).to eq(0)
        expect(json_response[:results]).to be_empty
      end
    end
  end
end
