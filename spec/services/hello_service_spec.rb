require 'rails_helper'

RSpec.describe HelloService, type: :service do
  describe '#greet' do
    let(:service) { described_class.new }
    let(:result) { service.greet }

    it 'returns a hash' do
      expect(result).to be_a(Hash)
    end

    it 'includes a welcome message' do
      expect(result[:message]).to eq("Hello World")
    end

    it 'includes the service name' do
      expect(result[:service]).to eq("Document Search Service v1")
    end

    it 'includes operational status' do
      expect(result[:status]).to eq("operational")
    end

    it 'includes a timestamp' do
      expect(result[:timestamp]).to be_present
      expect { DateTime.parse(result[:timestamp]) }.not_to raise_error
    end

    it 'returns all expected keys' do
      expect(result.keys).to match_array([:message, :service, :status, :timestamp])
    end
  end
end
