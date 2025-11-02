class DocumentService
  def index_document(params)
    document = Document.new(params)
    if document.save
      { success: true, document: document, message: "Document indexed successfully" }
    else
      { success: false, errors: document.errors.full_messages }
    end
  end

  def search_documents(query, tenant_id)
    # Placeholder: will be enhanced with full-text search later
    documents = Document.by_tenant(tenant_id)
                       .where("title ILIKE ? OR content ILIKE ?", "%#{sanitize_sql_like(query)}%", "%#{sanitize_sql_like(query)}%")
                       .order(created_at: :desc)
                       .limit(100)

    {
      success: true,
      results: documents,
      count: documents.count,
      query: query,
      tenant_id: tenant_id
    }
  end

  def get_document(id, tenant_id)
    document = Document.by_tenant(tenant_id).find_by(id: id)
    if document
      { success: true, document: document }
    else
      { success: false, error: "Document not found" }
    end
  end

  def delete_document(id, tenant_id)
    document = Document.by_tenant(tenant_id).find_by(id: id)
    if document
      document.destroy
      { success: true, message: "Document deleted successfully" }
    else
      { success: false, error: "Document not found" }
    end
  end

  private

  def sanitize_sql_like(string)
    string.gsub(/[\\%_]/) { |m| "\\#{m}" }
  end
end
