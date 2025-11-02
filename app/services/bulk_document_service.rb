class BulkDocumentService
  def bulk_create(documents_data)
    start_time = Time.current
    successful = 0
    failed = 0
    errors = []

    ActiveRecord::Base.transaction do
      documents_data.each_with_index do |doc_data, index|
        begin
          document = Document.create!(
            title: doc_data[:title] || doc_data["title"],
            content: doc_data[:content] || doc_data["content"],
            tenant_id: doc_data[:tenant_id] || doc_data["tenant_id"],
            metadata: doc_data[:metadata] || doc_data["metadata"] || {}
          )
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

    {
      success: true,
      deleted_count: deleted_count
    }
  end

  def bulk_delete_all
    # Only for test cleanup
    deleted_count = Document.delete_all

    {
      success: true,
      deleted_count: deleted_count
    }
  end
end
