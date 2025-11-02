# Elasticsearch Configuration
require 'elasticsearch'

# Parse multiple URLs from environment
elasticsearch_urls = ENV.fetch('ELASTICSEARCH_URL', 'http://localhost:9200').split(',').map(&:strip)

Elasticsearch::Client.new(
  urls: elasticsearch_urls,
  retry_on_failure: 3,
  request_timeout: 30,
  log: Rails.env.development?,
  transport_options: {
    request: { timeout: 30 }
  }
)

# Global Elasticsearch client configuration
ELASTICSEARCH_CONFIG = {
  enabled: ENV.fetch('ELASTICSEARCH_ENABLED', 'true') == 'true',
  urls: elasticsearch_urls,
  index_prefix: 'docsearch',
  number_of_shards: 2,      # One shard per node
  number_of_replicas: 1     # One replica for redundancy
}.freeze

Rails.logger.info "Elasticsearch: #{ELASTICSEARCH_CONFIG[:enabled] ? 'Enabled' : 'Disabled'}"
Rails.logger.info "Elasticsearch URLs: #{elasticsearch_urls.join(', ')}" if ELASTICSEARCH_CONFIG[:enabled]
