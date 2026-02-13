#!/usr/bin/env bash
set -euo pipefail

# Marketo REST API CLI
# Usage: marketo.sh <command> [options]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check required env vars
check_env() {
    local missing=()
    [[ -z "${MARKETO_CLIENT_ID:-}" ]] && missing+=("MARKETO_CLIENT_ID")
    [[ -z "${MARKETO_CLIENT_SECRET:-}" ]] && missing+=("MARKETO_CLIENT_SECRET")
    [[ -z "${MARKETO_MUNCHKIN_ID:-}" ]] && missing+=("MARKETO_MUNCHKIN_ID")
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        echo '{"success":false,"error":"Missing environment variables: '"${missing[*]}"'"}'
        exit 1
    fi
}

# Get access token
get_token() {
    local base_url="https://${MARKETO_MUNCHKIN_ID}.mktorest.com"
    local response
    response=$(curl -s "${base_url}/identity/oauth/token?grant_type=client_credentials&client_id=${MARKETO_CLIENT_ID}&client_secret=${MARKETO_CLIENT_SECRET}")
    echo "$response" | jq -r '.access_token // empty'
}

# API call helper
api_call() {
    local method="$1"
    local endpoint="$2"
    local data="${3:-}"
    local token
    token=$(get_token)
    
    if [[ -z "$token" ]]; then
        echo '{"success":false,"error":"Failed to get access token"}'
        return 1
    fi
    
    local base_url="https://${MARKETO_MUNCHKIN_ID}.mktorest.com"
    local url="${base_url}${endpoint}"
    
    if [[ "$method" == "GET" ]]; then
        curl -s -H "Authorization: Bearer ${token}" "$url"
    else
        curl -s -X "$method" -H "Authorization: Bearer ${token}" -H "Content-Type: application/json" -d "$data" "$url"
    fi
}

# Commands
cmd_search_leads() {
    local filter_type=""
    local filter_values=""
    local fields="email,firstName,lastName,company,id,createdAt,updatedAt"
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --filter-type) filter_type="$2"; shift 2 ;;
            --filter-values) filter_values="$2"; shift 2 ;;
            --fields) fields="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    if [[ -z "$filter_type" || -z "$filter_values" ]]; then
        echo '{"success":false,"error":"Required: --filter-type and --filter-values"}'
        return 1
    fi
    
    local endpoint="/rest/v1/leads.json?filterType=${filter_type}&filterValues=${filter_values}&fields=${fields}"
    local response
    response=$(api_call GET "$endpoint")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_update_lead() {
    local id=""
    local lookup_field=""
    local lookup_value=""
    local fields=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --id) id="$2"; shift 2 ;;
            --lookup-field) lookup_field="$2"; shift 2 ;;
            --lookup-value) lookup_value="$2"; shift 2 ;;
            --fields) fields="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    if [[ -z "$fields" ]]; then
        echo '{"success":false,"error":"Required: --fields (JSON object)"}'
        return 1
    fi
    
    local input_data
    if [[ -n "$id" ]]; then
        input_data=$(echo "$fields" | jq --arg id "$id" '. + {id:($id|tonumber)}')
    elif [[ -n "$lookup_field" && -n "$lookup_value" ]]; then
        input_data=$(echo "$fields" | jq --arg lf "$lookup_field" --arg lv "$lookup_value" '. + {($lf):$lv}')
    else
        echo '{"success":false,"error":"Required: --id OR (--lookup-field and --lookup-value)"}'
        return 1
    fi
    
    local payload
    payload=$(jq -n --arg action "updateOnly" --argjson input "[$input_data]" '{action:$action,input:$input}')
    
    # Set lookupField - required for both id and custom lookup fields
    if [[ -n "$id" ]]; then
        payload=$(echo "$payload" | jq '. + {lookupField:"id"}')
    elif [[ -n "$lookup_field" ]]; then
        payload=$(echo "$payload" | jq --arg lf "$lookup_field" '. + {lookupField:$lf}')
    fi
    
    local response
    response=$(api_call POST "/rest/v1/leads.json" "$payload")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_get_activity_types() {
    local response
    response=$(api_call GET "/rest/v1/activities/types.json")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_describe_leads() {
    local search=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --search) search="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    local response
    response=$(api_call GET "/rest/v1/leads/describe2.json")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        if [[ -n "$search" ]]; then
            # Fuzzy search: filter fields where displayName or name contains search term (case-insensitive)
            # describe2 nests fields under .result[0].fields
            echo "$response" | jq --arg s "$search" '{
                success: true,
                data: [.result[0].fields[] | select(
                    ((.displayName // "") | ascii_downcase | contains($s | ascii_downcase)) or
                    ((.name // "") | ascii_downcase | contains($s | ascii_downcase))
                ) | {displayName, apiName: .name, dataType}],
                requestId: .requestId
            }'
        else
            # Return all fields with simplified structure
            echo "$response" | jq '{
                success: true,
                count: (.result[0].fields | length),
                data: [.result[0].fields[] | {displayName, apiName: .name, dataType}],
                requestId: .requestId
            }'
        fi
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

# Resolve activity type names to IDs
resolve_activity_types() {
    local search_terms="$1"
    local types_response
    types_response=$(api_call GET "/rest/v1/activities/types.json")
    
    if ! echo "$types_response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo ""
        return
    fi
    
    # Convert search terms to lowercase, split by comma
    local ids=()
    IFS=',' read -ra terms <<< "$search_terms"
    
    for term in "${terms[@]}"; do
        # Trim whitespace and lowercase
        term=$(echo "$term" | tr '[:upper:]' '[:lower:]' | xargs)
        
        # Search for matching activity types (case-insensitive partial match)
        local matched_ids
        matched_ids=$(echo "$types_response" | jq -r --arg term "$term" '
            .result[] | 
            select(.name | ascii_downcase | contains($term)) | 
            .id
        ')
        
        for id in $matched_ids; do
            ids+=("$id")
        done
    done
    
    # Remove duplicates, limit to 10, and join with commas
    printf '%s\n' "${ids[@]}" | sort -u | head -10 | tr '\n' ',' | sed 's/,$//'
}

cmd_get_activities() {
    local lead_id=""
    local activity_types=""
    local activity_names=""
    local next_page_token=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --lead-id) lead_id="$2"; shift 2 ;;
            --activity-types) activity_types="$2"; shift 2 ;;
            --types) activity_names="$2"; shift 2 ;;
            --next-page-token) next_page_token="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    # If natural language types provided, resolve them to IDs
    if [[ -n "$activity_names" && -z "$activity_types" ]]; then
        activity_types=$(resolve_activity_types "$activity_names")
        if [[ -z "$activity_types" ]]; then
            echo '{"success":false,"error":"Could not resolve activity type names. Use get_activity_types to see available types."}'
            return 1
        fi
    fi
    
    # First get paging token if not provided
    if [[ -z "$next_page_token" ]]; then
        local since_date
        since_date=$(date -u -v-90d +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u -d "90 days ago" +"%Y-%m-%dT%H:%M:%SZ")
        local paging_response
        paging_response=$(api_call GET "/rest/v1/activities/pagingtoken.json?sinceDatetime=${since_date}")
        next_page_token=$(echo "$paging_response" | jq -r '.nextPageToken // empty')
    fi
    
    local endpoint="/rest/v1/activities.json?nextPageToken=${next_page_token}"
    [[ -n "$lead_id" ]] && endpoint="${endpoint}&leadIds=${lead_id}"
    [[ -n "$activity_types" ]] && endpoint="${endpoint}&activityTypeIds=${activity_types}"
    
    local response
    response=$(api_call GET "$endpoint")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,moreResult:.moreResult,nextPageToken:.nextPageToken,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_find_programs() {
    local name=""
    local type=""
    local offset=0
    local max_return=200
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name) name="$2"; shift 2 ;;
            --type) type="$2"; shift 2 ;;
            --offset) offset="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    local endpoint="/rest/asset/v1/programs.json?offset=${offset}&maxReturn=${max_return}"
    [[ -n "$name" ]] && endpoint="${endpoint}&name=${name}"
    [[ -n "$type" ]] && endpoint="${endpoint}&filterType=type&filterValues=${type}"
    
    local response
    response=$(api_call GET "$endpoint")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_find_smart_campaigns() {
    local name=""
    local program_id=""
    local offset=0
    local max_return=200
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name) name="$2"; shift 2 ;;
            --program-id) program_id="$2"; shift 2 ;;
            --offset) offset="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    local endpoint="/rest/asset/v1/smartCampaigns.json?offset=${offset}&maxReturn=${max_return}"
    [[ -n "$name" ]] && endpoint="${endpoint}&name=${name}"
    [[ -n "$program_id" ]] && endpoint="${endpoint}&programId=${program_id}"
    
    local response
    response=$(api_call GET "$endpoint")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

cmd_find_folders() {
    local name=""
    local parent_id=""
    local root_only="false"
    local offset=0
    local max_return=200
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --name) name="$2"; shift 2 ;;
            --parent-id) parent_id="$2"; shift 2 ;;
            --root) root_only="true"; shift ;;
            --offset) offset="$2"; shift 2 ;;
            *) shift ;;
        esac
    done
    
    local endpoint
    if [[ -n "$parent_id" ]]; then
        endpoint="/rest/asset/v1/folder/${parent_id}/content.json?offset=${offset}&maxReturn=${max_return}"
    else
        endpoint="/rest/asset/v1/folders.json?offset=${offset}&maxReturn=${max_return}"
        [[ -n "$name" ]] && endpoint="${endpoint}&name=${name}"
        [[ "$root_only" == "true" ]] && endpoint="${endpoint}&root=true"
    fi
    
    local response
    response=$(api_call GET "$endpoint")
    
    if echo "$response" | jq -e '.success == true' > /dev/null 2>&1; then
        echo "$response" | jq '{success:true,data:.result,requestId:.requestId}'
    else
        echo "$response" | jq '{success:false,error:.errors[0].message,requestId:.requestId}'
    fi
}

# Main
check_env

command="${1:-help}"
shift || true

case "$command" in
    search_leads) cmd_search_leads "$@" ;;
    update_lead) cmd_update_lead "$@" ;;
    get_activities) cmd_get_activities "$@" ;;
    get_activity_types) cmd_get_activity_types "$@" ;;
    describe_leads) cmd_describe_leads "$@" ;;
    find_programs) cmd_find_programs "$@" ;;
    find_smart_campaigns) cmd_find_smart_campaigns "$@" ;;
    find_folders) cmd_find_folders "$@" ;;
    help|*)
        echo "Marketo CLI"
        echo ""
        echo "Commands:"
        echo "  search_leads        Search leads by filter"
        echo "  update_lead         Update lead fields"
        echo "  get_activities      Get lead activity history"
        echo "  get_activity_types  List all activity types"
        echo "  describe_leads      List/search lead fields"
        echo "  find_programs       Find programs"
        echo "  find_smart_campaigns Find smart campaigns"
        echo "  find_folders        Find folders"
        echo ""
        echo "See SKILL.md for detailed usage."
        ;;
esac
