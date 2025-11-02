class ElasticsearchService
  attr_reader :client

  def initialize
    @client = Elasticsearch::Client.new(
      urls: ELASTICSEARCH_CONFIG[:urls],
      retry_on_failure: 3,
      request_timeout: 30
    )
  end

  # Check if Elasticsearch is enabled and available
  def enabled?
    ELASTICSEARCH_CONFIG[:enabled]
  end

  def healthy?
    return false unless enabled?

    client.cluster.health['status'] != 'red'
  rescue => e
    Rails.logger.error "Elasticsearch health check failed: #{e.message}"
    false
  end

  # Get tenant-specific index name
  def tenant_index_name(tenant_id)
    # Use tenant-specific indices for partitioning
    "#{ELASTICSEARCH_CONFIG[:index_prefix]}_#{sanitize_tenant_id(tenant_id)}"
  end

  # Initialize index for a tenant (with proper mappings)
  def create_tenant_index(tenant_id)
    return unless enabled?

    index_name = tenant_index_name(tenant_id)

    return if index_exists?(index_name)

    client.indices.create(
      index: index_name,
      body: {
        settings: {
          number_of_shards: ELASTICSEARCH_CONFIG[:number_of_shards],
          number_of_replicas: ELASTICSEARCH_CONFIG[:number_of_replicas],
          analysis: {
            analyzer: {
              custom_text_analyzer: {
                type: 'custom',
                tokenizer: 'standard',
                filter: ['lowercase', 'asciifolding', 'english_stop', 'english_stemmer']
              },
              autocomplete_analyzer: {
                type: 'custom',
                tokenizer: 'standard',
                filter: ['lowercase', 'autocomplete_filter']
              }
            },
            filter: {
              english_stop: {
                type: 'stop',
                stopwords: '_english_'
              },
              english_stemmer: {
                type: 'stemmer',
                language: 'english'
              },
              autocomplete_filter: {
                type: 'edge_ngram',
                min_gram: 2,
                max_gram: 20
              }
            }
          }
        },
        mappings: {
          properties: {
            title: {
              type: 'text',
              analyzer: 'custom_text_analyzer',
              fields: {
                keyword: { type: 'keyword' },
                autocomplete: {
                  type: 'text',
                  analyzer: 'autocomplete_analyzer',
                  search_analyzer: 'standard'
                }
              }
            },
            content: {
              type: 'text',
              analyzer: 'custom_text_analyzer'
            },
            tenant_id: {
              type: 'keyword'
            },
            metadata: {
              type: 'object',
              enabled: true
            },
            created_at: {
              type: 'date'
            },
            updated_at: {
              type: 'date'
            }
          }
        }
      }
    )

    Rails.logger.info "Created Elasticsearch index: #{index_name}"
  rescue Elasticsearch::Transport::Transport::Errors::BadRequest => e
    Rails.logger.error "Failed to create index #{index_name}: #{e.message}"
  end

  # Index a document
  def index_document(document)
    return unless enabled?

    index_name = tenant_index_name(document.tenant_id)
    create_tenant_index(document.tenant_id)

    client.index(
      index: index_name,
      id: document.id,
      body: {
        title: document.title,
        content: document.content,
        tenant_id: document.tenant_id,
        metadata: document.metadata || {},
        created_at: document.created_at,
        updated_at: document.updated_at
      }
    )

    Rails.logger.debug "Indexed document #{document.id} in #{index_name}"
  rescue => e
    Rails.logger.error "Failed to index document #{document.id}: #{e.message}"
    raise
  end

  # Bulk index documents
  def bulk_index_documents(documents)
    return unless enabled?
    return if documents.empty?

    # Group documents by tenant for efficient indexing
    documents.group_by(&:tenant_id).each do |tenant_id, tenant_docs|
      index_name = tenant_index_name(tenant_id)
      create_tenant_index(tenant_id)

      body = []
      tenant_docs.each do |doc|
        body << { index: { _index: index_name, _id: doc.id } }
        body << {
          title: doc.title,
          content: doc.content,
          tenant_id: doc.tenant_id,
          metadata: doc.metadata || {},
          created_at: doc.created_at,
          updated_at: doc.updated_at
        }
      end

      response = client.bulk(body: body)

      if response['errors']
        errors = response['items'].select { |item| item['index']['error'] }
        Rails.logger.error "Bulk index errors: #{errors}"
      else
        Rails.logger.info "Bulk indexed #{tenant_docs.size} documents for tenant #{tenant_id}"
      end
    end
  rescue => e
    Rails.logger.error "Bulk index failed: #{e.message}"
    raise
  end

  # Delete a document
  def delete_document(document)
    return unless enabled?

    index_name = tenant_index_name(document.tenant_id)
    return unless index_exists?(index_name)

    client.delete(
      index: index_name,
      id: document.id
    )

    Rails.logger.debug "Deleted document #{document.id} from #{index_name}"
  rescue Elasticsearch::Transport::Transport::Errors::NotFound
    Rails.logger.warn "Document #{document.id} not found in Elasticsearch"
  rescue => e
    Rails.logger.error "Failed to delete document #{document.id}: #{e.message}"
  end

  # Delete all documents for a tenant
  def delete_tenant_documents(tenant_id)
    return unless enabled?

    index_name = tenant_index_name(tenant_id)
    return unless index_exists?(index_name)

    response = client.delete_by_query(
      index: index_name,
      body: {
        query: {
          match_all: {}
        }
      }
    )

    Rails.logger.info "Deleted #{response['deleted']} documents from #{index_name}"
    response['deleted']
  rescue => e
    Rails.logger.error "Failed to delete tenant documents: #{e.message}"
    0
  end

  # Search documents with advanced features
  def search(query, tenant_id, options = {})
    return { results: [], total: 0, took: 0 } unless enabled?

    index_name = tenant_index_name(tenant_id)
    return { results: [], total: 0, took: 0 } unless index_exists?(index_name)

    size = options[:size] || 100
    from = options[:from] || 0
    highlight = options[:highlight] != false
    fuzzy = options[:fuzzy] != false

    search_body = build_search_query(query, fuzzy, highlight)
    search_body[:size] = size
    search_body[:from] = from

    response = client.search(
      index: index_name,
      body: search_body
    )

    {
      results: parse_search_results(response),
      total: response['hits']['total']['value'],
      took: response['took'],
      max_score: response['hits']['max_score']
    }
  rescue => e
    Rails.logger.error "Search failed: #{e.message}"
    { results: [], total: 0, took: 0, error: e.message }
  end

  # Autocomplete suggestions
  def autocomplete(query, tenant_id, field: 'title', size: 10)
    return [] unless enabled?

    index_name = tenant_index_name(tenant_id)
    return [] unless index_exists?(index_name)

    response = client.search(
      index: index_name,
      body: {
        size: size,
        query: {
          match: {
            "#{field}.autocomplete": {
              query: query,
              operator: 'and'
            }
          }
        },
        _source: [field]
      }
    )

    response['hits']['hits'].map { |hit| hit['_source'][field] }.compact.uniq
  rescue => e
    Rails.logger.error "Autocomplete failed: #{e.message}"
    []
  end

  # Aggregations (faceting)
  def aggregate(tenant_id, field, size: 10)
    return [] unless enabled?

    index_name = tenant_index_name(tenant_id)
    return [] unless index_exists?(index_name)

    response = client.search(
      index: index_name,
      body: {
        size: 0,
        aggs: {
          field_values: {
            terms: {
              field: field,
              size: size
            }
          }
        }
      }
    )

    response['aggregations']['field_values']['buckets'].map do |bucket|
      { value: bucket['key'], count: bucket['doc_count'] }
    end
  rescue => e
    Rails.logger.error "Aggregation failed: #{e.message}"
    []
  end

  # Get cluster info
  def cluster_info
    return {} unless enabled?

    {
      cluster_name: client.cluster.health['cluster_name'],
      status: client.cluster.health['status'],
      number_of_nodes: client.cluster.health['number_of_nodes'],
      number_of_data_nodes: client.cluster.health['number_of_data_nodes'],
      active_primary_shards: client.cluster.health['active_primary_shards'],
      active_shards: client.cluster.health['active_shards'],
      relocating_shards: client.cluster.health['relocating_shards'],
      initializing_shards: client.cluster.health['initializing_shards'],
      unassigned_shards: client.cluster.health['unassigned_shards']
    }
  rescue => e
    Rails.logger.error "Failed to get cluster info: #{e.message}"
    {}
  end

  # List all tenant indices
  def list_tenant_indices
    return [] unless enabled?

    indices = client.cat.indices(format: 'json')
    indices.select { |idx| idx['index'].start_with?(ELASTICSEARCH_CONFIG[:index_prefix]) }
           .map { |idx| idx['index'] }
  rescue => e
    Rails.logger.error "Failed to list indices: #{e.message}"
    []
  end

  private

  def index_exists?(index_name)
    client.indices.exists?(index: index_name)
  rescue => e
    Rails.logger.error "Failed to check index existence: #{e.message}"
    false
  end

  def sanitize_tenant_id(tenant_id)
    # Elasticsearch index names must be lowercase and cannot contain special characters
    tenant_id.to_s.downcase.gsub(/[^a-z0-9_-]/, '_')
  end

  def build_search_query(query, fuzzy, highlight)
    search_body = {
      query: {
        multi_match: {
          query: query,
          fields: ['title^2', 'content'],  # Boost title matches
          type: 'best_fields',
          operator: 'or',
          minimum_should_match: '75%'
        }
      }
    }

    # Add fuzziness for typo tolerance
    if fuzzy
      search_body[:query][:multi_match][:fuzziness] = 'AUTO'
      search_body[:query][:multi_match][:prefix_length] = 2
    end

    # Add highlighting
    if highlight
      search_body[:highlight] = {
        fields: {
          title: {
            pre_tags: ['<em>'],
            post_tags: ['</em>'],
            number_of_fragments: 0
          },
          content: {
            pre_tags: ['<em>'],
            post_tags: ['</em>'],
            fragment_size: 150,
            number_of_fragments: 3
          }
        }
      }
    end

    search_body
  end

  def parse_search_results(response)
    response['hits']['hits'].map do |hit|
      result = hit['_source']
      result['id'] = hit['_id']
      result['score'] = hit['_score']

      if hit['highlight']
        result['highlighted_title'] = hit['highlight']['title']&.first
        result['highlighted_content'] = hit['highlight']['content']
      end

      result
    end
  end
end
