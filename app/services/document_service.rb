class DocumentService
  def initialize
    @es_service = ElasticsearchService.new
  end

  def index_document(params)
    document = Document.new(params)
    if document.save
      # Index in Elasticsearch asynchronously
      index_to_elasticsearch(document)

      { success: true, document: document, message: "Document indexed successfully" }
    else
      { success: false, errors: document.errors.full_messages }
    end
  end

  def search_documents(query, tenant_id, options = {})
    # Use Elasticsearch if enabled, fallback to PostgreSQL
    if @es_service.enabled? && @es_service.healthy?
      search_with_elasticsearch(query, tenant_id, options)
    else
      search_with_postgres(query, tenant_id)
    end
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
      # Delete from Elasticsearch
      delete_from_elasticsearch(document)

      document.destroy
      { success: true, message: "Document deleted successfully" }
    else
      { success: false, error: "Document not found" }
    end
  end

  private

  def search_with_elasticsearch(query, tenant_id, options = {})
    result = @es_service.search(query, tenant_id, options)

    # Fetch full document objects from database
    doc_ids = result[:results].map { |r| r['id'] }
    documents = Document.where(id: doc_ids, tenant_id: tenant_id).index_by(&:id)

    # Enrich results with database data and preserve order
    enriched_results = result[:results].map do |es_doc|
      db_doc = documents[es_doc['id'].to_i]
      next unless db_doc

      {
        id: db_doc.id,
        title: db_doc.title,
        content: db_doc.content.truncate(200),
        tenant_id: db_doc.tenant_id,
        created_at: db_doc.created_at,
        score: es_doc['score'],
        highlighted_title: es_doc['highlighted_title'],
        highlighted_content: es_doc['highlighted_content']
      }
    end.compact

    {
      success: true,
      results: enriched_results,
      count: result[:total],
      query: query,
      tenant_id: tenant_id,
      took_ms: result[:took],
      max_score: result[:max_score],
      search_engine: 'elasticsearch'
    }
  rescue => e
    Rails.logger.error "Elasticsearch search failed, falling back to PostgreSQL: #{e.message}"
    search_with_postgres(query, tenant_id)
  end

  def search_with_postgres(query, tenant_id)
    documents = Document.by_tenant(tenant_id)
                       .where("title ILIKE ? OR content ILIKE ?", "%#{sanitize_sql_like(query)}%", "%#{sanitize_sql_like(query)}%")
                       .order(created_at: :desc)
                       .limit(100)

    {
      success: true,
      results: documents.map { |doc|
        {
          id: doc.id,
          title: doc.title,
          content: doc.content.truncate(200),
          tenant_id: doc.tenant_id,
          created_at: doc.created_at
        }
      },
      count: documents.count,
      query: query,
      tenant_id: tenant_id,
      search_engine: 'postgres'
    }
  end

  def index_to_elasticsearch(document)
    return unless @es_service.enabled?

    @es_service.index_document(document)
  rescue => e
    Rails.logger.error "Failed to index document #{document.id} in Elasticsearch: #{e.message}"
    # Don't fail the request if Elasticsearch indexing fails
  end

  def delete_from_elasticsearch(document)
    return unless @es_service.enabled?

    @es_service.delete_document(document)
  rescue => e
    Rails.logger.error "Failed to delete document #{document.id} from Elasticsearch: #{e.message}"
    # Don't fail the request if Elasticsearch deletion fails
  end

  def sanitize_sql_like(string)
    string.gsub(/[\\%_]/) { |m| "\\#{m}" }
  end
end
