module Api
  module V1
    class BulkDocumentsController < ApplicationController
      # Only allow bulk operations in test/development environments
      before_action :check_environment

      # POST /api/v1/bulk_documents
      def create
        documents_data = params[:documents]

        if documents_data.blank?
          render json: { error: "documents parameter is required" }, status: :bad_request
          return
        end

        unless documents_data.is_a?(Array)
          render json: { error: "documents must be an array" }, status: :bad_request
          return
        end

        service = BulkDocumentService.new
        result = service.bulk_create(documents_data)

        if result[:success]
          render json: {
            message: "Bulk upload completed",
            total_requested: result[:total_requested],
            successful: result[:successful],
            failed: result[:failed],
            errors: result[:errors],
            duration_ms: result[:duration_ms]
          }, status: :created
        else
          render json: {
            error: result[:error],
            details: result[:details]
          }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/bulk_documents
      def destroy
        tenant_id = params[:tenant_id]

        if tenant_id.blank?
          render json: { error: "tenant_id parameter is required" }, status: :bad_request
          return
        end

        service = BulkDocumentService.new
        result = service.bulk_delete(tenant_id)

        render json: {
          message: "Bulk delete completed",
          deleted_count: result[:deleted_count],
          tenant_id: tenant_id
        }, status: :ok
      end

      private

      def check_environment
        unless Rails.env.test? || Rails.env.development?
          render json: {
            error: "Bulk operations are only allowed in test and development environments"
          }, status: :forbidden
        end
      end
    end
  end
end
