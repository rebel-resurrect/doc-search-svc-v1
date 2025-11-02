module Api
  module V1
    class DocumentsController < ApplicationController
      before_action :validate_tenant_id, only: [:create, :show, :destroy]

      # POST /api/v1/documents
      def create
        service = DocumentService.new
        result = service.index_document(document_params)

        if result[:success]
          render json: {
            id: result[:document].id,
            title: result[:document].title,
            tenant_id: result[:document].tenant_id,
            message: result[:message],
            created_at: result[:document].created_at
          }, status: :created
        else
          render json: { errors: result[:errors] }, status: :unprocessable_entity
        end
      end

      # GET /api/v1/documents/:id
      def show
        service = DocumentService.new
        result = service.get_document(params[:id], tenant_id)

        if result[:success]
          render json: result[:document], status: :ok
        else
          render json: { error: result[:error] }, status: :not_found
        end
      end

      # DELETE /api/v1/documents/:id
      def destroy
        service = DocumentService.new
        result = service.delete_document(params[:id], tenant_id)

        if result[:success]
          render json: { message: result[:message] }, status: :ok
        else
          render json: { error: result[:error] }, status: :not_found
        end
      end

      private

      def document_params
        params.require(:document).permit(:title, :content, :tenant_id, metadata: {})
      end

      def tenant_id
        params[:tenant_id] || params.dig(:document, :tenant_id)
      end

      def validate_tenant_id
        unless tenant_id.present?
          render json: { error: "Tenant ID is required" }, status: :bad_request
        end
      end
    end
  end
end
