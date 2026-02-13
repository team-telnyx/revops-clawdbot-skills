---
name: marketo
description: "Marketo REST API integration. Search leads, update records, check activity history, find programs, smart campaigns, and folders."
author: "Tyron Pretorius"
version: "1.1.0"
metadata:
  openclaw:
    emoji: "📊"
    requires:
      bins: ["curl", "jq"]
  requires:
    env:
      - MARKETO_CLIENT_ID
      - MARKETO_CLIENT_SECRET
      - MARKETO_MUNCHKIN_ID
---

# Marketo Skill

**Full Marketo REST API integration.** Search and modify leads, check activity history, browse programs, smart campaigns, and folders.

---

## Overview

This skill provides direct access to Marketo's REST API:

✅ **Lead Operations**
- Search leads by email, id, or custom fields
- Update lead fields
- Get lead activity history

✅ **Asset Discovery**
- Find programs by name, type, or folder
- Find smart campaigns
- Browse folder hierarchy

---

## Setup

### 1. Get API Credentials

In Marketo Admin → LaunchPoint:
1. Create a new service (or use existing)
2. Note the **Client ID** and **Client Secret**
3. Find your **Munchkin Account ID** in Admin → Integration → Munchkin

### 2. Set Environment Variables

```bash
export MARKETO_CLIENT_ID="your-client-id"
export MARKETO_CLIENT_SECRET="your-client-secret"
export MARKETO_MUNCHKIN_ID="123-ABC-456"
```

### 3. Test Connection

```bash
bash scripts/test.sh
```

---

## Usage

### Search Leads

```bash
# By email
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user@example.com"

# By multiple emails
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user1@example.com,user2@example.com"

# By lead ID
bash scripts/marketo.sh search_leads --filter-type id --filter-values "12345"
```

### Update Lead

```bash
# Update by email (lookup key)
bash scripts/marketo.sh update_lead --lookup-field email --lookup-value "user@example.com" --fields '{"firstName":"John","company":"Acme"}'

# Update by ID
bash scripts/marketo.sh update_lead --id 12345 --fields '{"leadScore":50}'
```

### Get Lead Activities

```bash
# Get all activities for a lead
bash scripts/marketo.sh get_activities --lead-id 12345

# Filter by activity type IDs
bash scripts/marketo.sh get_activities --lead-id 12345 --activity-types "1,6,7"

# Filter by natural language (auto-resolves to IDs)
bash scripts/marketo.sh get_activities --lead-id 12345 --types "form, email"
bash scripts/marketo.sh get_activities --lead-id 12345 --types "click email, open email, fill out form"
```

### List Activity Types

```bash
# Get all available activity types (names + IDs)
bash scripts/marketo.sh get_activity_types
```

### Describe Lead Fields

```bash
# List all available lead fields
bash scripts/marketo.sh describe_leads

# Search for specific fields (fuzzy match on displayName or API name)
bash scripts/marketo.sh describe_leads --search "handoff"
bash scripts/marketo.sh describe_leads --search "score"
bash scripts/marketo.sh describe_leads --search "email"
```

### Find Programs

```bash
# List all programs
bash scripts/marketo.sh find_programs

# Search by name
bash scripts/marketo.sh find_programs --name "2026 Q1"

# Filter by type (program, nurture, event, webinar)
bash scripts/marketo.sh find_programs --type nurture
```

### Find Smart Campaigns

```bash
# List all smart campaigns
bash scripts/marketo.sh find_smart_campaigns

# Search by name
bash scripts/marketo.sh find_smart_campaigns --name "Lead Scoring"

# Filter by program
bash scripts/marketo.sh find_smart_campaigns --program-id 1234
```

### Find Folders

```bash
# List root folders
bash scripts/marketo.sh find_folders

# Get folder contents
bash scripts/marketo.sh find_folders --parent-id 5678

# Search by name
bash scripts/marketo.sh find_folders --name "Email Templates"
```

---

## Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `MARKETO_CLIENT_ID` | Yes | LaunchPoint API client ID |
| `MARKETO_CLIENT_SECRET` | Yes | LaunchPoint API client secret |
| `MARKETO_MUNCHKIN_ID` | Yes | Munchkin Account ID (e.g., 123-ABC-456) |

---

## Activity Type Reference

Common activity type IDs:
- `1` - Visit Web Page
- `2` - Fill Out Form
- `6` - Send Email
- `7` - Email Delivered
- `8` - Email Bounced
- `9` - Unsubscribe Email
- `10` - Open Email
- `11` - Click Email
- `12` - New Lead
- `13` - Change Data Value
- `21` - Add to List
- `22` - Remove from List
- `23` - Add to Opportunity
- `34` - Add to Nurture
- `37` - Add to SFDC Campaign

---

## Error Handling

All scripts return JSON with:
- `success`: boolean
- `data`: response payload (on success)
- `error`: error message (on failure)
- `requestId`: Marketo request ID for debugging

---

## Agent Usage Guide

This skill is designed for agent use. Users will speak naturally; translate their requests into API calls.

### Common Request Patterns

| User Says | Action |
|-----------|--------|
| "Look up john@example.com in Marketo" | `search_leads --filter-type email --filter-values "john@example.com"` |
| "What's the activity history for this lead?" | `get_activities --lead-id <id> --types "email, form, web"` |
| "Show me their email engagement" | `get_activities --lead-id <id> --types "open email, click email, send email"` |
| "Did they fill out any forms?" | `get_activities --lead-id <id> --types "fill out form"` |
| "Update their company to Acme" | `update_lead --id <id> --fields '{"company":"Acme"}'` |
| "Find the Q1 nurture program" | `find_programs --name "Q1" --type nurture` |
| "What smart campaigns are in this program?" | `find_smart_campaigns --program-id <id>` |
| "Where are the email templates?" | `find_folders --name "email"` |
| "What fields are available for handoffs?" | `describe_leads --search "handoff"` |
| "What's the API name for lead score?" | `describe_leads --search "score"` |

### Multi-Step Workflows

**"What emails has john@example.com opened?"**
1. `search_leads --filter-type email --filter-values "john@example.com"` → get lead ID
2. `get_activities --lead-id <id> --types "open email"` → get opens

**"Update the lead score for everyone at acme.com"**
1. `search_leads --filter-type email --filter-values "*@acme.com"` → get lead IDs
2. For each: `update_lead --id <id> --fields '{"leadScore":50}'`

**"Find all form submissions from the Product Launch program"**
1. `find_programs --name "Product Launch"` → get program ID
2. `find_smart_campaigns --program-id <id>` → understand campaign structure
3. `get_activities --types "fill out form"` → filter results by program

### Response Formatting

When presenting results to users:
- Summarize key fields (don't dump raw JSON)
- For leads: name, email, company, score, last activity
- For activities: date, type, details (email name, form name, page URL)
- For programs: name, type, status, channel
- Offer to dig deeper ("Want to see their full activity history?")

### Error Handling

- **No results**: "I couldn't find anyone with that email in Marketo"
- **Auth error**: "I'm having trouble connecting to Marketo — credentials may need refreshing"
- **Rate limit**: "Marketo is rate-limiting me — try again in 20 seconds"

---

## Notes

- API rate limits: 50,000 calls/day, 100 calls/20 seconds
- Lead queries: max 300 leads per request
- Activity queries: max 300 records per page (use paging token)
