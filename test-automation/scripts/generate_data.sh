#!/bin/bash

# Data Generation Script for Document Search Service
# Generates random test data based on configuration profiles

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
CONFIG_FILE="$SCRIPT_DIR/../config/data_config.json"
DATA_DIR="$SCRIPT_DIR/../data"
OUTPUT_FILE="$DATA_DIR/generated_data.json"

# Helper functions
print_success() { echo -e "${GREEN}✓ $1${NC}"; }
print_error() { echo -e "${RED}✗ $1${NC}"; }
print_info() { echo -e "${BLUE}ℹ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠ $1${NC}"; }

# Check dependencies
check_dependencies() {
    if ! command -v jq &> /dev/null; then
        print_error "jq is required but not installed. Install with: brew install jq (macOS) or apt-get install jq (Linux)"
        exit 1
    fi
}

# Load profile from config
load_profile() {
    local profile="$1"

    if [ ! -f "$CONFIG_FILE" ]; then
        print_error "Config file not found: $CONFIG_FILE"
        exit 1
    fi

    if ! jq -e ".profiles.$profile" "$CONFIG_FILE" > /dev/null 2>&1; then
        print_error "Profile '$profile' not found in config"
        print_info "Available profiles:"
        jq -r '.profiles | keys[]' "$CONFIG_FILE"
        exit 1
    fi

    jq ".profiles.$profile" "$CONFIG_FILE"
}

# Generate random word
generate_word() {
    local length=$((RANDOM % 8 + 3))
    # TODO : This might need OS-specifc adjustments.
    LC_ALL=C tr -dc 'A-Za-z' < /dev/urandom | head -c $length
}

# Generate random sentence
generate_sentence() {
    local word_count="$1"
    local sentence=""

    for ((i=0; i<word_count; i++)); do
        sentence="$sentence $(generate_word)"
    done

    # Capitalize first letter
    echo "$sentence" | sed 's/^ //' | sed 's/^./\u&/'
}

# Generate document content
generate_content() {
    local min_lines="$1"
    local max_lines="$2"
    local words_per_line="$3"

    local line_count=$((RANDOM % (max_lines - min_lines + 1) + min_lines))
    local content=""

    for ((i=0; i<line_count; i++)); do
        local line=$(generate_sentence $words_per_line)
        content="${content}${line}. "
    done

    echo "$content"
}

# Generate random title
generate_title() {
    local titles=$(jq -r '.sample_titles[]' "$CONFIG_FILE")
    local title_array=($titles)
    local random_index=$((RANDOM % ${#title_array[@]}))
    echo "${title_array[$random_index]} - $(generate_word | sed 's/^./\u&/')"
}

# Generate data for profile
generate_data() {
    local profile="$1"

    print_info "Loading profile: $profile"
    local config=$(load_profile "$profile")

    local tenant_count=$(echo "$config" | jq -r '.tenants.count')
    local tenant_prefix=$(echo "$config" | jq -r '.tenants.prefix')
    local min_docs=$(echo "$config" | jq -r '.documents.min_per_tenant')
    local max_docs=$(echo "$config" | jq -r '.documents.max_per_tenant')
    local min_lines=$(echo "$config" | jq -r '.documents.content.min_lines')
    local max_lines=$(echo "$config" | jq -r '.documents.content.max_lines')
    local words_per_line=$(echo "$config" | jq -r '.documents.content.words_per_line')

    print_info "Profile: $profile"
    print_info "Tenants: $tenant_count"
    print_info "Documents per tenant: $min_docs-$max_docs"
    print_info "Content lines: $min_lines-$max_lines"

    # Create data directory
    mkdir -p "$DATA_DIR"

    # Start JSON array
    echo "[" > "$OUTPUT_FILE"

    local total_docs=0
    local first_doc=true

    for ((tenant_num=1; tenant_num<=tenant_count; tenant_num++)); do
        local tenant_id="${tenant_prefix}_$(printf "%03d" $tenant_num)"
        local doc_count=$((RANDOM % (max_docs - min_docs + 1) + min_docs))

        print_info "Generating $doc_count documents for $tenant_id..."

        for ((doc_num=1; doc_num<=doc_count; doc_num++)); do
            local title=$(generate_title)
            local content=$(generate_content $min_lines $max_lines $words_per_line)

            # Add comma before all but first document
            if [ "$first_doc" = false ]; then
                echo "," >> "$OUTPUT_FILE"
            fi
            first_doc=false

            # Generate JSON object
            jq -n \
                --arg title "$title" \
                --arg content "$content" \
                --arg tenant_id "$tenant_id" \
                '{
                    title: $title,
                    content: $content,
                    tenant_id: $tenant_id,
                    metadata: {
                        generated: true,
                        profile: "'$profile'",
                        tenant_number: '$tenant_num',
                        doc_number: '$doc_num'
                    }
                }' >> "$OUTPUT_FILE"

            total_docs=$((total_docs + 1))

            # Progress indicator
            if [ $((doc_num % 100)) -eq 0 ]; then
                echo -n "."
            fi
        done
        echo ""
    done

    # Close JSON array
    echo "" >> "$OUTPUT_FILE"
    echo "]" >> "$OUTPUT_FILE"

    print_success "Generated $total_docs documents for $tenant_count tenants"
    print_info "Output file: $OUTPUT_FILE"

    # Generate metadata file
    local metadata_file="$DATA_DIR/metadata.json"
    jq -n \
        --arg profile "$profile" \
        --arg timestamp "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
        --arg total_docs "$total_docs" \
        --arg tenant_count "$tenant_count" \
        '{
            profile: $profile,
            generated_at: $timestamp,
            total_documents: ($total_docs | tonumber),
            tenant_count: ($tenant_count | tonumber),
            data_file: "generated_data.json"
        }' > "$metadata_file"

    print_success "Metadata saved to: $metadata_file"
}

# Show usage
show_usage() {
    echo "Usage: $0 [PROFILE]"
    echo ""
    echo "Generate random test data based on configuration profile"
    echo ""
    echo "Available profiles:"
    jq -r '.profiles | to_entries[] | "  \(.key) - \(.value.description)"' "$CONFIG_FILE"
    echo ""
    echo "Examples:"
    echo "  $0 smoke      # Generate smoke test data"
    echo "  $0 small      # Generate small dataset"
    echo "  $0 medium     # Generate medium dataset"
    echo ""
}

# Main
main() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║     Test Data Generator                            ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"

    check_dependencies

    if [ $# -eq 0 ]; then
        show_usage
        exit 1
    fi

    local profile="$1"

    print_info "Starting data generation..."
    generate_data "$profile"
    print_success "Data generation complete!"
}

main "$@"
