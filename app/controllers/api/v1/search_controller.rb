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

        render json: {
          query: result[:query],
          tenant_id: result[:tenant_id],
          count: result[:count],
          results: result[:results].map do |doc|
            {
              id: doc.id,
              title: doc.title,
              content: doc.content.truncate(200),
              tenant_id: doc.tenant_id,
              created_at: doc.created_at
            }
          end
        }, status: :ok
      end
    end
  end
end
