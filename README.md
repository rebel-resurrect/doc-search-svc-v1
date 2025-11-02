# Document Search Service v1

A distributed document search service prototype capable of searching through millions of documents with sub-second response times. Built with Ruby on Rails as an API-only backend.

## Overview

This service demonstrates enterprise-grade architectural patterns including:
- Multi-tenancy with strict tenant isolation
- Full-text search capabilities
- RESTful API design
- Service layer pattern for business logic separation
- Comprehensive test coverage with RSpec

## Features

- Index documents with metadata
- Full-text search across title and content
- Tenant-isolated operations
- Document CRUD operations
- JSON API responses
- PostgreSQL database with optimized indexes

## Requirements

- Ruby 3.4+ (see `.ruby-version`)
- PostgreSQL 13+
- Rails 8.0+
- Bundler

## Quick Start

### Option 1: Docker (Recommended)

The easiest way to get started! Requires Docker Desktop or Docker Engine.

```bash
# Start all services (builds on first run)
./search-svc-v1 start

# Check status
./search-svc-v1 status

# View logs
./search-svc-v1 logs

# Run tests
./search-svc-v1 test

# Stop services
./search-svc-v1 stop
```

The API will be available at `http://localhost:3000`

See [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md) for comprehensive Docker documentation.

### Option 2: Local Development (Without Docker)

Requires Ruby 3.4+, PostgreSQL, and Bundler installed locally.

#### 1. Install Dependencies

```bash
bundle install
```

#### 2. Database Setup

```bash
# Create the database
rails db:create

# Run migrations
rails db:migrate
```

#### 3. Run Tests

```bash
# Run all tests
bundle exec rspec

# Run with detailed output
bundle exec rspec --format documentation
```

All 65 tests should pass!

#### 4. Start the Server

```bash
rails server
```

The API will be available at `http://localhost:3000`

### Test the API

#### Health Check
```bash
curl http://localhost:3000/api/v1/hello
```

#### Index a Document
```bash
curl -X POST http://localhost:3000/api/v1/documents \
  -H "Content-Type: application/json" \
  -d '{
    "document": {
      "title": "Getting Started with Ruby",
      "content": "Ruby is a dynamic, open source programming language...",
      "tenant_id": "tenant_001",
      "metadata": {"category": "tutorial"}
    }
  }'
```

#### Search Documents
```bash
curl "http://localhost:3000/api/v1/search?q=Ruby&tenant=tenant_001"
```

#### Get Document Details
```bash
curl "http://localhost:3000/api/v1/documents/1?tenant_id=tenant_001"
```

#### Delete a Document
```bash
curl -X DELETE "http://localhost:3000/api/v1/documents/1?tenant_id=tenant_001"
```

## API Documentation

For complete API documentation, see [API_DOCUMENTATION.md](API_DOCUMENTATION.md)

### Available Endpoints

- `GET /api/v1/hello` - Health check
- `POST /api/v1/documents` - Index a new document
- `GET /api/v1/search?q={query}&tenant={tenantId}` - Search documents
- `GET /api/v1/documents/:id` - Retrieve document details
- `DELETE /api/v1/documents/:id` - Remove a document

## Architecture

### Service Layer Pattern

```
Controllers → Services → Models → Database
```

- **Controllers**: Handle HTTP requests/responses, parameter validation
- **Services**: Contain business logic and orchestrate data operations
- **Models**: Define data structure, validations, and database interactions

### Key Components

1. **HelloController & HelloService**: Health check endpoint
2. **DocumentsController**: CRUD operations for documents
3. **SearchController**: Full-text search functionality
4. **DocumentService**: Business logic for document operations
5. **Document Model**: Data validation and tenant scoping

## Database Schema

### Documents Table

| Column | Type | Constraints |
|--------|------|-------------|
| id | bigint | Primary Key |
| title | string | NOT NULL, Indexed |
| content | text | NOT NULL |
| tenant_id | string | NOT NULL, Indexed |
| metadata | jsonb | Default: {} |
| created_at | timestamp | Indexed |
| updated_at | timestamp | - |

### Indexes

- `tenant_id` - For tenant isolation and fast tenant-based queries
- `title` - For title-based searches
- `created_at` - For chronological ordering

## Testing

The application has comprehensive test coverage across multiple levels:

### Unit & Integration Tests

- **Model Tests**: Validations and scopes
- **Service Tests**: Business logic and data operations
- **Controller Tests**: HTTP responses and API behavior

### Test Automation Framework

End-to-end testing and performance benchmarking tools located in `test-automation/`:

- **Smoke Tests**: 8 automated E2E tests covering all API endpoints
- **Load Testing**: Configurable data generation and bulk upload
- **Test Management**: Unified CLI for setup, generation, seeding, and teardown


### Test Suite Structure

```
spec/
├── controllers/
│   └── api/v1/
│       ├── hello_controller_spec.rb
│       ├── documents_controller_spec.rb
│       └── search_controller_spec.rb
├── services/
│   ├── hello_service_spec.rb
│   └── document_service_spec.rb
├── models/
│   └── document_spec.rb
└── factories/
    └── documents.rb
```

### Running Unit Tests

```bash
# Run all unit tests
bundle exec rspec

# Run controller tests only
bundle exec rspec spec/controllers

# Run a specific test file
bundle exec rspec spec/services/document_service_spec.rb

# Run tests matching a pattern
bundle exec rspec --example "search documents"
```

### Running Smoke Tests
```bash
# Generate test data first
./test-automation/test-mgmt full smoke

# Quick E2E verification
./test-automation/scripts/smoke_test.sh
```

#### Sample report
```
{
  "timestamp": "2025-11-02T17:06:35Z",
  "total_tests": 18,
  "passed": 18,
  "failed": 0,
  "pass_rate": 100.00,
  "results": [
    "PASS: Health check endpoint returns 200",
    "PASS: Health check returns 'Hello World'",
    "PASS: Service name is present",
    "PASS: Document creation returns 201",
    "PASS: Created document has an ID",
    "PASS: Document retrieval returns 200",
    "PASS: Retrieved document has correct title",
    "PASS: Retrieved document has correct tenant_id",
    "PASS: Search returns 200",
    "PASS: Search returns result count",
    "PASS: Search returns correct query",
    "PASS: Cannot access document from different tenant",
    "PASS: Returns 400 for missing tenant_id",
    "PASS: Returns 400 for missing query parameter",
    "PASS: Bulk upload returns 201",
    "PASS: All 3 documents uploaded successfully",
    "PASS: Document deletion returns 200",
    "PASS: Deleted document returns 404"
  ]
}
```

## Docker Deployment

The service is fully containerized and includes a management script for easy operations.

### search-svc-v1 Management Tool

The `search-svc-v1` bash script provides a unified interface for all Docker operations:

```bash
# Service management
./search-svc-v1 start        # Start all containers
./search-svc-v1 stop         # Stop all containers
./search-svc-v1 restart      # Restart all containers
./search-svc-v1 status       # Show service health status

# Development
./search-svc-v1 logs [svc]   # View logs (all or specific service)
./search-svc-v1 shell        # Open bash in app container
./search-svc-v1 console      # Open Rails console
./search-svc-v1 test         # Run RSpec tests

# Database operations
./search-svc-v1 db:migrate   # Run migrations
./search-svc-v1 db:reset     # Reset database (destroys data)
./search-svc-v1 db:seed      # Seed database

# Utilities
./search-svc-v1 cleanup      # Remove containers and volumes
./search-svc-v1 exec <cmd>   # Execute custom command
```

### Container Architecture

- **app**: Rails API application (Port 3000)
- **postgres**: PostgreSQL 16 database (Port 5432)
- **Network**: Isolated bridge network for container communication
- **Volumes**: Persistent storage for database, gems, and cache

### Adding New Services

The infrastructure is designed to be extensible. To add services like Redis or Elasticsearch:

1. Add service definition to `docker-compose.yml`
2. Update `.env` with configuration
3. Add health checks to `search-svc-v1` script
4. Update documentation

See [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md) for detailed examples of adding Redis and Elasticsearch.

## Multi-Tenancy

The service implements strict tenant isolation:

- Every document belongs to exactly one tenant
- Search results are automatically filtered by tenant
- Cross-tenant access is prevented at the service layer
- All API operations require a `tenant_id`

## Current Status

**CHECKPOINT 1 - COMPLETED**

- Rails API-only application created
- Hello World controller and service implemented
- RSpec configured with comprehensive test coverage
- All tests passing (65 examples, 0 failures)

**CHECKPOINT 2 - COMPLETED**

- Document CRUD endpoints implemented
- Search endpoint implemented
- Multi-tenancy with tenant isolation
- Service layer for business logic
- Comprehensive test coverage for all endpoints
- All tests passing

**CHECKPOINT 3 - COMPLETED (Docker Deployment)**

- Full Docker containerization with Docker Compose
- `search-svc-v1` management script for all operations
- PostgreSQL container with persistent volumes
- Development and production Dockerfiles
- Environment-based configuration (.env files)
- Extensible architecture for adding services (Redis, Elasticsearch)
- Health checks and monitoring
- Comprehensive deployment documentation

**CHECKPOINT 4 - COMPLETED (Test Automation)**

- Complete test automation framework in `test-automation/`
- Bulk upload API for test data (test/dev environments only)
- Configurable data generation with 5 profiles (smoke to xlarge)
- `test-mgmt` tool for setup/generate/seed/teardown
- Automated smoke tests (8 E2E test cases)
- JSON reports for test results and benchmarks
- Extensible for CI/CD integration

**CHECKPOINT 5 - COMPLETED (Elasticsearch Integration)**

- 2-node Elasticsearch 8.11 cluster with high availability
- Tenant-level index partitioning (separate index per tenant)
- Automatic failover to PostgreSQL if Elasticsearch unavailable
- Advanced search features:
  - Relevance ranking with BM25 algorithm
  - Fuzzy matching for typo tolerance (Levenshtein distance)
  - Search term highlighting in results
  - Custom text analyzers with stemming and stop words
  - Autocomplete support with edge n-grams
  - Aggregations for faceting
- Dual-write architecture (PostgreSQL + Elasticsearch)
- Bulk indexing optimization
- Comprehensive ElasticsearchService with 300+ lines
- Health monitoring for cluster status

## Future Enhancements

To meet the full functional requirements (10M+ documents, <500ms response time, 1000+ QPS), the following enhancements are planned:

### Performance Optimizations
- ✅ **Elasticsearch integration** - Completed with 2-node cluster
- Redis caching layer for frequently accessed data
- Query result caching
- Connection pooling optimization
- Database read replicas for scaling reads
- CDN for static assets

### Scalability
- Horizontal scaling with load balancing
- Database sharding strategy
- Background job processing (Sidekiq)
- API rate limiting
- Pagination for search results
- Bulk indexing capabilities

### Search Features
- ✅ **Relevance ranking** - BM25 algorithm with field boosting
- ✅ **Fuzzy matching** - Levenshtein distance for typo tolerance
- ✅ **Search highlighting** - Highlight matched terms in results
- ✅ **Custom analyzers** - Stemming, stop words, asciifolding
- ✅ **Autocomplete** - Edge n-gram tokenization (API ready)
- ✅ **Aggregations** - Faceting support (API ready)
- Synonym support - Token filter configuration
- More like this - Find similar documents
- Percolate queries - Reverse search

### Security & Monitoring
- JWT authentication
- API key management
- Role-based authorization
- Input sanitization and XSS protection
- Rate limiting per tenant
- Performance monitoring (New Relic/DataDog)
- Search analytics
- Error tracking (Sentry)

## Development

### Code Style

This project follows the Ruby Style Guide and uses RuboCop for linting:

```bash
bundle exec rubocop
```

### Database Console

```bash
# Rails console
rails console

# Database console
rails dbconsole
```

## License

This project is a prototype for demonstration purposes.
