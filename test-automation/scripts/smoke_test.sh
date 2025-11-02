#!/bin/bash

# Smoke Test Script for Document Search Service
# Runs end-to-end tests to verify basic functionality

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
API_BASE_URL="${API_BASE_URL:-http://localhost:3000/api/v1}"
REPORTS_DIR="$SCRIPT_DIR/../reports"

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Test results array
declare -a TEST_RESULTS

# Helper functions
print_success() { echo -e "${GREEN}✓ $1${NC}"; }
print_error() { echo -e "${RED}✗ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠ $1${NC}"; }
print_test() { echo -e "${CYAN}▶ $1${NC}"; }

# Banner
print_banner() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║     Smoke Test Suite                               ║"
    echo "║     Document Search Service                        ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Assert functions
assert_equals() {
    local expected="$1"
    local actual="$2"
    local message="$3"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [ "$expected" = "$actual" ]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        print_success "$message"
        TEST_RESULTS+=("PASS: $message")
        return 0
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        print_error "$message"
        print_error "  Expected: $expected"
        print_error "  Actual: $actual"
        TEST_RESULTS+=("FAIL: $message")
        return 1
    fi
}

assert_not_empty() {
    local value="$1"
    local message="$2"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [ -n "$value" ] && [ "$value" != "null" ]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        print_success "$message"
        TEST_RESULTS+=("PASS: $message")
        return 0
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        print_error "$message"
        print_error "  Value was empty or null"
        TEST_RESULTS+=("FAIL: $message")
        return 1
    fi
}

assert_status_code() {
    local expected="$1"
    local actual="$2"
    local message="$3"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [ "$expected" = "$actual" ]; then
        PASSED_TESTS=$((PASSED_TESTS + 1))
        print_success "$message (Status: $actual)"
        TEST_RESULTS+=("PASS: $message")
        return 0
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
        print_error "$message"
        print_error "  Expected status: $expected"
        print_error "  Actual status: $actual"
        TEST_RESULTS+=("FAIL: $message")
        return 1
    fi
}

# Test: API Health Check
test_health_check() {
    print_test "Test 1: API Health Check"

    local response=$(curl -s -w "\n%{http_code}" "$API_BASE_URL/hello")
    local body=$(echo "$response" | sed '$d')
    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "200" "$status" "Health check endpoint returns 200"

    local message=$(echo "$body" | jq -r '.message')
    assert_equals "Hello World" "$message" "Health check returns 'Hello World'"

    local service=$(echo "$body" | jq -r '.service')
    assert_not_empty "$service" "Service name is present"

    echo ""
}

# Test: Create Document
test_create_document() {
    print_test "Test 2: Create Document"

    local tenant_id="smoke_test_$(date +%s)"
    local doc_data='{
        "document": {
            "title": "Smoke Test Document",
            "content": "This is a smoke test document for testing the API.",
            "tenant_id": "'$tenant_id'",
            "metadata": {"test": true}
        }
    }'

    local response=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE_URL/documents" \
        -H "Content-Type: application/json" \
        -d "$doc_data")

    local body=$(echo "$response" | awk 'NR < NF {print $0}')
    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "201" "$status" "Document creation returns 201"

    echo $response

    local doc_id=$(echo "$body" | jq -r '.id')
    assert_not_empty "$doc_id" "Created document has an ID"

    # Store for later tests
    export SMOKE_TEST_DOC_ID="$doc_id"
    export SMOKE_TEST_TENANT_ID="$tenant_id"

    echo ""
}

# Test: Retrieve Document
test_retrieve_document() {
    print_test "Test 3: Retrieve Document"

    if [ -z "$SMOKE_TEST_DOC_ID" ]; then
        print_error "Document ID not available, skipping test"
        return 1
    fi

    local response=$(curl -s -w "\n%{http_code}" \
        "$API_BASE_URL/documents/$SMOKE_TEST_DOC_ID?tenant_id=$SMOKE_TEST_TENANT_ID")

    local body=$(echo "$response" | awk 'NR < NF {print $0}')
    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "200" "$status" "Document retrieval returns 200"

    local title=$(echo "$body" | jq -r '.title')
    assert_equals "Smoke Test Document" "$title" "Retrieved document has correct title"

    local tenant=$(echo "$body" | jq -r '.tenant_id')
    assert_equals "$SMOKE_TEST_TENANT_ID" "$tenant" "Retrieved document has correct tenant_id"

    echo ""
}

# Test: Search Documents
test_search_documents() {
    print_test "Test 4: Search Documents"

    if [ -z "$SMOKE_TEST_TENANT_ID" ]; then
        print_error "Tenant ID not available, skipping test"
        return 1
    fi

    local response=$(curl -s -w "\n%{http_code}" \
        "$API_BASE_URL/search?q=smoke&tenant=$SMOKE_TEST_TENANT_ID")

    local body=$(echo "$response" | awk 'NR < NF {print $0}')
    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "200" "$status" "Search returns 200"

    local count=$(echo "$body" | jq -r '.count')
    assert_not_empty "$count" "Search returns result count"

    local query=$(echo "$body" | jq -r '.query')
    assert_equals "smoke" "$query" "Search returns correct query"

    echo ""
}

# Test: Tenant Isolation
test_tenant_isolation() {
    print_test "Test 5: Tenant Isolation"

    if [ -z "$SMOKE_TEST_DOC_ID" ]; then
        print_error "Document ID not available, skipping test"
        return 1
    fi

    local wrong_tenant="wrong_tenant_123"
    local response=$(curl -s -w "\n%{http_code}" \
        "$API_BASE_URL/documents/$SMOKE_TEST_DOC_ID?tenant_id=$wrong_tenant")

    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "404" "$status" "Cannot access document from different tenant"

    echo ""
}

# Test: Invalid Requests
test_invalid_requests() {
    print_test "Test 6: Invalid Requests"

    # Missing tenant_id
    local response=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE_URL/documents" \
        -H "Content-Type: application/json" \
        -d '{"document": {"title": "Test", "content": "Test"}}')

    local status=$(echo "$response" | awk 'END {print $0}')
    assert_status_code "400" "$status" "Returns 400 for missing tenant_id"

    # Missing query parameter
    response=$(curl -s -w "\n%{http_code}" "$API_BASE_URL/search?tenant=test")
    status=$(echo "$response" | awk 'END {print $0}')
    assert_status_code "400" "$status" "Returns 400 for missing query parameter"

    echo ""
}

# Test: Bulk Upload
test_bulk_upload() {
    print_test "Test 7: Bulk Upload"

    local tenant_id="smoke_bulk_$(date +%s)"
    local bulk_data='{"documents": [
        {"title": "Bulk Doc 1", "content": "Content 1", "tenant_id": "'$tenant_id'"},
        {"title": "Bulk Doc 2", "content": "Content 2", "tenant_id": "'$tenant_id'"},
        {"title": "Bulk Doc 3", "content": "Content 3", "tenant_id": "'$tenant_id'"}
    ]}'

    local response=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE_URL/bulk_documents" \
        -H "Content-Type: application/json" \
        -d "$bulk_data")

    local body=$(echo "$response" | awk 'NR < NF {print $0}')
    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "201" "$status" "Bulk upload returns 201"

    local successful=$(echo "$body" | jq -r '.successful')
    assert_equals "3" "$successful" "All 3 documents uploaded successfully"

    export SMOKE_BULK_TENANT_ID="$tenant_id"

    echo ""
}

# Test: Delete Document
test_delete_document() {
    print_test "Test 8: Delete Document"

    if [ -z "$SMOKE_TEST_DOC_ID" ]; then
        print_error "Document ID not available, skipping test"
        return 1
    fi

    local response=$(curl -s -w "\n%{http_code}" -X DELETE \
        "$API_BASE_URL/documents/$SMOKE_TEST_DOC_ID?tenant_id=$SMOKE_TEST_TENANT_ID")

    local status=$(echo "$response" | awk 'END {print $0}')

    assert_status_code "200" "$status" "Document deletion returns 200"

    # Verify deletion
    response=$(curl -s -w "\n%{http_code}" \
        "$API_BASE_URL/documents/$SMOKE_TEST_DOC_ID?tenant_id=$SMOKE_TEST_TENANT_ID")

    status=$(echo "$response" | awk 'END {print $0}')
    assert_status_code "404" "$status" "Deleted document returns 404"

    echo ""
}

# Cleanup test data
cleanup_test_data() {
    print_test "Cleanup: Removing test data"

    # Delete bulk test tenant
    if [ -n "$SMOKE_BULK_TENANT_ID" ]; then
        curl -s -X DELETE "$API_BASE_URL/bulk_documents?tenant_id=$SMOKE_BULK_TENANT_ID" > /dev/null
        print_info "Deleted bulk test data"
    fi

    echo ""
}

# Generate test report
generate_report() {
    local report_file="$REPORTS_DIR/smoke_test_$(date +%Y%m%d_%H%M%S).json"
    mkdir -p "$REPORTS_DIR"

    local pass_rate=0
    if [ $TOTAL_TESTS -gt 0 ]; then
        pass_rate=$(awk "BEGIN {printf \"%.2f\", ($PASSED_TESTS / $TOTAL_TESTS) * 100}")
    fi

    jq -n \
        --arg timestamp "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
        --arg total "$TOTAL_TESTS" \
        --arg passed "$PASSED_TESTS" \
        --arg failed "$FAILED_TESTS" \
        --arg pass_rate "$pass_rate" \
        --argjson results "$(printf '%s\n' "${TEST_RESULTS[@]}" | jq -R . | jq -s .)" \
        '{
            timestamp: $timestamp,
            total_tests: ($total | tonumber),
            passed: ($passed | tonumber),
            failed: ($failed | tonumber),
            pass_rate: ($pass_rate | tonumber),
            results: $results
        }' > "$report_file"

    print_info "Report saved: $report_file"
}

# Print summary
print_summary() {
    echo ""
    echo "════════════════════════════════════════════════════"
    echo "                  TEST SUMMARY"
    echo "════════════════════════════════════════════════════"
    echo -e "Total Tests:  ${BLUE}$TOTAL_TESTS${NC}"
    echo -e "Passed:       ${GREEN}$PASSED_TESTS${NC}"
    echo -e "Failed:       ${RED}$FAILED_TESTS${NC}"

    if [ $TOTAL_TESTS -gt 0 ]; then
        local pass_rate=$(awk "BEGIN {printf \"%.1f\", ($PASSED_TESTS / $TOTAL_TESTS) * 100}")
        echo -e "Pass Rate:    ${CYAN}$pass_rate%${NC}"
    fi

    echo "════════════════════════════════════════════════════"

    if [ $FAILED_TESTS -eq 0 ]; then
        echo -e "${GREEN}✓ All tests passed!${NC}"
        return 0
    else
        echo -e "${RED}✗ Some tests failed${NC}"
        return 1
    fi
}

# Main test execution
main() {
    print_banner

    print_info "API Base URL: $API_BASE_URL"
    print_info "Starting smoke tests..."
    echo ""

    # Run all tests
    test_health_check
    test_create_document
    test_retrieve_document
    test_search_documents
    test_tenant_isolation
    test_invalid_requests
    test_bulk_upload
    test_delete_document

    # Cleanup
    cleanup_test_data

    # Generate report
    generate_report

    # Print summary
    print_summary

    # Exit with appropriate code
    exit $FAILED_TESTS
}

main "$@"
