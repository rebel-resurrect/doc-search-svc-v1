# Document Search Service API Documentation

## Overview

A distributed document search service API capable of handling millions of documents with multi-tenancy support, built with Ruby on Rails.

## Base URL

```
http://localhost:3000/api/v1
```

## Endpoints

### 1. Health Check (Hello World)

**Endpoint:** `GET /api/v1/hello`

**Description:** Returns service health status and information.

**Response:**
```json
{
  "message": "Hello World",
  "service": "Document Search Service v1",
  "status": "operational",
  "timestamp": "2025-11-02T09:45:00Z"
}
```

---

### 2. Index a Document

**Endpoint:** `POST /api/v1/documents`

**Description:** Index a new document for search.

**Request Body:**
```json
{
  "document": {
    "title": "Sample Document Title",
    "content": "Full text content of the document...",
    "tenant_id": "tenant_001",
    "metadata": {
      "source": "api",
      "category": "documentation"
    }
  }
}
```

**Required Fields:**
- `title`: string (required)
- `content`: string (required)
- `tenant_id`: string (required)
- `metadata`: object (optional, defaults to {})

**Success Response (201 Created):**
```json
{
  "id": 1,
  "title": "Sample Document Title",
  "tenant_id": "tenant_001",
  "message": "Document indexed successfully",
  "created_at": "2025-11-02T09:45:00Z"
}
```

**Error Response (422 Unprocessable Entity):**
```json
{
  "errors": [
    "Title can't be blank",
    "Content can't be blank"
  ]
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "Tenant ID is required"
}
```

---

### 3. Search Documents

**Endpoint:** `GET /api/v1/search`

**Description:** Full-text search across documents for a specific tenant.

**Query Parameters:**
- `q`: Search query string (required)
- `tenant`: Tenant ID (required)

**Example Request:**
```
GET /api/v1/search?q=ruby&tenant=tenant_001
```

**Success Response (200 OK):**
```json
{
  "query": "ruby",
  "tenant_id": "tenant_001",
  "count": 2,
  "results": [
    {
      "id": 1,
      "title": "Ruby Programming Guide",
      "content": "Learn Ruby programming from scratch. Ruby is a dynamic...",
      "tenant_id": "tenant_001",
      "created_at": "2025-11-02T09:45:00Z"
    },
    {
      "id": 2,
      "title": "Rails Framework",
      "content": "Ruby on Rails is a web application framework...",
      "tenant_id": "tenant_001",
      "created_at": "2025-11-02T09:40:00Z"
    }
  ]
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "Query parameter 'q' is required"
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "Tenant parameter 'tenant' is required"
}
```

**Notes:**
- Search is performed across both title and content fields
- Content is truncated to 200 characters in results
- Results are ordered by creation date (newest first)
- Maximum 100 results per query

---

### 4. Retrieve Document Details

**Endpoint:** `GET /api/v1/documents/:id`

**Description:** Retrieve full details of a specific document.

**Query Parameters:**
- `tenant_id`: Tenant ID (required)

**Example Request:**
```
GET /api/v1/documents/1?tenant_id=tenant_001
```

**Success Response (200 OK):**
```json
{
  "id": 1,
  "title": "Sample Document Title",
  "content": "Full text content of the document...",
  "tenant_id": "tenant_001",
  "metadata": {
    "source": "api",
    "category": "documentation"
  },
  "created_at": "2025-11-02T09:45:00Z",
  "updated_at": "2025-11-02T09:45:00Z"
}
```

**Error Response (404 Not Found):**
```json
{
  "error": "Document not found"
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "Tenant ID is required"
}
```

**Notes:**
- Tenant isolation is enforced - documents can only be accessed by their owning tenant

---

### 5. Delete a Document

**Endpoint:** `DELETE /api/v1/documents/:id`

**Description:** Remove a document from the index.

**Query Parameters:**
- `tenant_id`: Tenant ID (required)

**Example Request:**
```
DELETE /api/v1/documents/1?tenant_id=tenant_001
```

**Success Response (200 OK):**
```json
{
  "message": "Document deleted successfully"
}
```

**Error Response (404 Not Found):**
```json
{
  "error": "Document not found"
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "Tenant ID is required"
}
```

**Notes:**
- Tenant isolation is enforced - documents can only be deleted by their owning tenant

---

## Multi-Tenancy

All document operations enforce strict tenant isolation:
- Documents are scoped to a specific tenant via `tenant_id`
- Search results only include documents belonging to the requesting tenant
- Attempts to access/modify documents from other tenants will return 404 Not Found
- The tenant_id must be provided with every request

## Error Codes

| Status Code | Description |
|-------------|-------------|
| 200 | OK - Request successful |
| 201 | Created - Document successfully indexed |
| 400 | Bad Request - Missing required parameters |
| 404 | Not Found - Document doesn't exist or belongs to different tenant |
| 422 | Unprocessable Entity - Validation errors |
| 500 | Internal Server Error - Server error |

## Testing

Run the complete test suite:

```bash
bundle exec rspec
```

Run specific test file:

```bash
bundle exec rspec spec/controllers/api/v1/documents_controller_spec.rb
```

## Database Setup

```bash
# Create databases
rails db:create

# Run migrations
rails db:migrate

# For test environment
RAILS_ENV=test rails db:migrate
```

## Running the Server

```bash
# Development
rails server

# Or using bin/rails
bin/rails server
```

The API will be available at `http://localhost:3000`

## Architecture

### Service Layer Pattern

The application uses a service layer pattern to separate business logic from controllers:

- **Controllers** (`app/controllers/api/v1/`): Handle HTTP requests/responses
- **Services** (`app/services/`): Contain business logic and data operations
- **Models** (`app/models/`): Define data structure and validations

### Components

1. **HelloService** - Simple health check service
2. **DocumentService** - Handles all document operations:
   - `index_document`: Create and index new documents
   - `search_documents`: Full-text search with tenant isolation
   - `get_document`: Retrieve single document
   - `delete_document`: Remove document

### Database Schema

**documents table:**
- `id`: Primary key
- `title`: string (indexed, required)
- `content`: text (required)
- `tenant_id`: string (indexed, required)
- `metadata`: jsonb (default: {})
- `created_at`: timestamp (indexed)
- `updated_at`: timestamp

## Future Enhancements

Based on the functional requirements, the following enhancements are planned:

1. **Performance Optimization**
   - Implement PostgreSQL full-text search (pg_search gem)
   - Add Elasticsearch integration for advanced search
   - Implement caching layer (Redis)
   - Add pagination support

2. **Scalability**
   - Database connection pooling
   - Background job processing for bulk indexing
   - API rate limiting
   - Database sharding strategy

3. **Search Features**
   - Relevance ranking algorithms
   - Fuzzy matching
   - Autocomplete/suggestions
   - Advanced filters and faceting

4. **Security**
   - API authentication (JWT tokens)
   - Authorization layer
   - Input sanitization
   - Rate limiting per tenant

5. **Monitoring**
   - Performance metrics
   - Search analytics
   - Error tracking
   - Response time monitoring
