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

### 1. Install Dependencies

```bash
bundle install
```

### 2. Database Setup

```bash
# Create the database
rails db:create

# Run migrations
rails db:migrate
```

### 3. Run Tests

```bash
# Run all tests
bundle exec rspec

# Run with detailed output
bundle exec rspec --format documentation
```

All 65 tests should pass!

### 4. Start the Server

```bash
rails server
```

The API will be available at `http://localhost:3000`

### 5. Test the API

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

The application has comprehensive test coverage across:

- **Model Tests**: Validations and scopes
- **Service Tests**: Business logic and data operations
- **Controller Tests**: HTTP responses and API behavior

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

### Running Specific Tests

```bash
# Run controller tests only
bundle exec rspec spec/controllers

# Run a specific test file
bundle exec rspec spec/services/document_service_spec.rb

# Run tests matching a pattern
bundle exec rspec --example "search documents"
```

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

## Future Enhancements

To meet the full functional requirements (10M+ documents, <500ms response time, 1000+ QPS), the following enhancements are planned:

### Performance Optimizations
- PostgreSQL full-text search (tsvector/tsquery)
- Elasticsearch integration for advanced search
- Database read replicas
- Redis caching layer
- Query result caching
- Connection pooling optimization

### Scalability
- Horizontal scaling with load balancing
- Database sharding strategy
- Background job processing (Sidekiq)
- API rate limiting
- Pagination for search results
- Bulk indexing capabilities

### Search Features
- Relevance ranking algorithms
- Fuzzy matching and typo tolerance
- Autocomplete/suggestions
- Advanced filters and faceting
- Highlighting of search terms
- Synonym support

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
