class BulkDocumentService
  def initialize
    @es_service = ElasticsearchService.new
  end

  def bulk_create(documents_data)
    start_time = Time.current
    successful = 0
    failed = 0
    errors = []
    created_documents = []

    ActiveRecord::Base.transaction do
      documents_data.each_with_index do |doc_data, index|
        begin
          document = Document.create!(
            title: doc_data[:title] || doc_data["title"],
            content: doc_data[:content] || doc_data["content"],
            tenant_id: doc_data[:tenant_id] || doc_data["tenant_id"],
            metadata: doc_data[:metadata] || doc_data["metadata"] || {}
          )
          created_documents << document
          successful += 1
        rescue => e
          failed += 1
          errors << {
            index: index,
            data: doc_data.slice(:title, :tenant_id),
            error: e.message
          }
        end
      end
    end

    # Bulk index to Elasticsearch
    if created_documents.any?
      index_to_elasticsearch(created_documents)
    end

    duration_ms = ((Time.current - start_time) * 1000).round(2)

    {
      success: true,
      total_requested: documents_data.size,
      successful: successful,
      failed: failed,
      errors: errors.first(10), # Limit errors to first 10
      duration_ms: duration_ms
    }
  rescue => e
    {
      success: false,
      error: "Bulk creation failed",
      details: e.message
    }
  end

  def bulk_delete(tenant_id)
    deleted_count = Document.where(tenant_id: tenant_id).delete_all

    # Delete from Elasticsearch
    delete_from_elasticsearch(tenant_id)

    {
      success: true,
      deleted_count: deleted_count
    }
  end

  def bulk_delete_all
    # Only for test cleanup
    deleted_count = Document.delete_all

    # Clear all Elasticsearch indices
    clear_all_elasticsearch_indices

    {
      success: true,
      deleted_count: deleted_count
    }
  end

  private

  def index_to_elasticsearch(documents)
    return unless @es_service.enabled?

    @es_service.bulk_index_documents(documents)
  rescue => e
    Rails.logger.error "Failed to bulk index documents in Elasticsearch: #{e.message}"
    # Don't fail the request if Elasticsearch indexing fails
  end

  def delete_from_elasticsearch(tenant_id)
    return unless @es_service.enabled?

    @es_service.delete_tenant_documents(tenant_id)
  rescue => e
    Rails.logger.error "Failed to delete tenant documents from Elasticsearch: #{e.message}"
  end

  def clear_all_elasticsearch_indices
    return unless @es_service.enabled?

    # Get all tenant indices and delete them
    indices = @es_service.list_tenant_indices
    indices.each do |index_name|
      begin
        @es_service.client.indices.delete(index: index_name)
        Rails.logger.info "Deleted Elasticsearch index: #{index_name}"
      rescue => e
        Rails.logger.error "Failed to delete index #{index_name}: #{e.message}"
      end
    end
  rescue => e
    Rails.logger.error "Failed to clear Elasticsearch indices: #{e.message}"
  end
end
