module Api
  module V1
    class SearchController < ApplicationController
      # GET /api/v1/search?q={query}&tenant={tenantId}
      def index
        query = params[:q]
        tenant_id = params[:tenant]

        if query.blank?
          render json: { error: "Query parameter 'q' is required" }, status: :bad_request
          return
        end

        if tenant_id.blank?
          render json: { error: "Tenant parameter 'tenant' is required" }, status: :bad_request
          return
        end

        service = DocumentService.new
        result = service.search_documents(query, tenant_id)

        # Build response - results are already formatted as hashes
        response = {
          success: result[:success],
          query: result[:query],
          tenant_id: result[:tenant_id],
          count: result[:count],
          results: result[:results],
          search_engine: result[:search_engine]
        }

        # Add Elasticsearch-specific metadata if present
        response[:took_ms] = result[:took_ms] if result[:took_ms]
        response[:max_score] = result[:max_score] if result[:max_score]

        render json: response, status: :ok
      end
    end
  end
end
