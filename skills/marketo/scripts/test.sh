#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🔍 Checking environment variables..."

missing=()
[[ -z "${MARKETO_CLIENT_ID:-}" ]] && missing+=("MARKETO_CLIENT_ID")
[[ -z "${MARKETO_CLIENT_SECRET:-}" ]] && missing+=("MARKETO_CLIENT_SECRET")
[[ -z "${MARKETO_MUNCHKIN_ID:-}" ]] && missing+=("MARKETO_MUNCHKIN_ID")

if [[ ${#missing[@]} -gt 0 ]]; then
    echo "❌ Missing environment variables: ${missing[*]}"
    exit 1
fi
echo "✅ Environment variables set"

echo ""
echo "🔐 Testing authentication..."

base_url="https://${MARKETO_MUNCHKIN_ID}.mktorest.com"
response=$(curl -s "${base_url}/identity/oauth/token?grant_type=client_credentials&client_id=${MARKETO_CLIENT_ID}&client_secret=${MARKETO_CLIENT_SECRET}")

token=$(echo "$response" | jq -r '.access_token // empty')

if [[ -z "$token" ]]; then
    error=$(echo "$response" | jq -r '.error_description // .error // "Unknown error"')
    echo "❌ Authentication failed: $error"
    exit 1
fi
echo "✅ Authentication successful"

echo ""
echo "📊 Testing API access..."

# Test a simple API call
test_response=$(curl -s -H "Authorization: Bearer ${token}" "${base_url}/rest/v1/leads/describe.json")

if echo "$test_response" | jq -e '.success == true' > /dev/null 2>&1; then
    lead_fields=$(echo "$test_response" | jq '.result | length')
    echo "✅ API access confirmed (${lead_fields} lead fields available)"
else
    error=$(echo "$test_response" | jq -r '.errors[0].message // "Unknown error"')
    echo "❌ API access failed: $error"
    exit 1
fi

echo ""
echo "🎉 All tests passed! Marketo skill is ready."
