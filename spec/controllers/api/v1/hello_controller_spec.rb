require 'rails_helper'

RSpec.describe Api::V1::HelloController, type: :controller do
  describe 'GET #index' do
    let(:mock_service) { instance_double(HelloService) }
    let(:expected_response) do
      {
        message: "Hello World",
        service: "Document Search Service v1",
        status: "operational",
        timestamp: Time.current.iso8601
      }
    end

    before do
      allow(HelloService).to receive(:new).and_return(mock_service)
      allow(mock_service).to receive(:greet).and_return(expected_response)
    end

    it 'returns http success' do
      get :index
      expect(response).to have_http_status(:ok)
    end

    it 'calls HelloService#greet' do
      get :index
      expect(mock_service).to have_received(:greet)
    end

    it 'returns the service response as JSON' do
      get :index
      json_response = JSON.parse(response.body, symbolize_names: true)
      expect(json_response).to eq(expected_response)
    end

    it 'returns the correct content type' do
      get :index
      expect(response.content_type).to include('application/json')
    end
  end
end
