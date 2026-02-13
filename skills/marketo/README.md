# Marketo Skill

📊 **Full Marketo REST API integration for Clawdbot.** Search leads, modify records, check activity history, browse programs, smart campaigns, and folders.

## How It Works

Users talk to Clawdbot naturally in Slack/Telegram:
> "Look up sarah@acme.com in Marketo and show me her recent email engagement"

Clawdbot reads this skill, translates the request into API calls, and returns a human-readable summary:
> **Sarah Chen** (sarah@acme.com) - Acme Inc
> 
> Recent email activity:
> - ✉️ Opened "Q1 Product Update" — 2 days ago
> - 🔗 Clicked "See pricing" in "Feature Announcement" — 5 days ago
> - ✉️ Opened "Welcome Series #3" — 1 week ago

No CLI knowledge needed. Just ask.

---

## Prerequisites

- Marketo subscription with API access
- LaunchPoint API credentials (Client ID + Secret)
- Munchkin Account ID
- `curl` and `jq` installed

---

## Quick Start

```bash
# Set credentials
export MARKETO_CLIENT_ID="your-client-id"
export MARKETO_CLIENT_SECRET="your-client-secret"
export MARKETO_MUNCHKIN_ID="123-ABC-456"

# Test connection
bash scripts/test.sh

# Search for a lead
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user@example.com"
```

---

## Capabilities

### 🔍 Search Leads

Find leads by email, ID, or any indexed field.

```bash
# By email
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user@example.com"

# By multiple emails (comma-separated)
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user1@example.com,user2@example.com"

# By lead ID
bash scripts/marketo.sh search_leads --filter-type id --filter-values "12345"

# With custom fields
bash scripts/marketo.sh search_leads --filter-type email --filter-values "user@example.com" --fields "email,firstName,lastName,company,leadScore,leadSource"
```

**Returns:** Lead records with requested fields, creation/update timestamps.

---

### ✏️ Update Leads

Modify any lead field by ID or lookup field.

```bash
# Update by ID
bash scripts/marketo.sh update_lead --id 12345 --fields '{"firstName":"John","lastName":"Doe"}'

# Update by email lookup
bash scripts/marketo.sh update_lead --lookup-field email --lookup-value "user@example.com" --fields '{"company":"Acme Inc","leadScore":75}'

# Update multiple fields
bash scripts/marketo.sh update_lead --id 12345 --fields '{"leadStatus":"MQL","leadSource":"Webinar","industry":"Technology"}'
```

**Returns:** Update confirmation with lead ID and status.

---

### 📜 Activity History

Get complete activity log for any lead.

```bash
# All activities (last 90 days)
bash scripts/marketo.sh get_activities --lead-id 12345

# Filter by activity type
bash scripts/marketo.sh get_activities --lead-id 12345 --activity-types "10,11"  # Opens and clicks

# Common activity types:
#   1  = Visit Web Page
#   2  = Fill Out Form
#   6  = Send Email
#   7  = Email Delivered
#   10 = Open Email
#   11 = Click Email
#   12 = New Lead
#   13 = Change Data Value
```

**Returns:** Activity records with timestamps, details, and campaign info.

---

### 🔎 Describe Lead Fields

Discover what fields are available for leads.

```bash
# List all lead fields
bash scripts/marketo.sh describe_leads

# Search for specific fields (fuzzy match)
bash scripts/marketo.sh describe_leads --search "handoff"
bash scripts/marketo.sh describe_leads --search "score"
```

**Returns:** Field displayName, API name, and data type.

---

### 📁 Find Programs

Browse and search your Marketo programs.

```bash
# List all programs
bash scripts/marketo.sh find_programs

# Search by name
bash scripts/marketo.sh find_programs --name "2026 Q1 Campaign"

# Filter by type
bash scripts/marketo.sh find_programs --type nurture
bash scripts/marketo.sh find_programs --type event
bash scripts/marketo.sh find_programs --type webinar
```

**Returns:** Program ID, name, type, status, folder location.

---

### ⚡ Find Smart Campaigns

Discover smart campaigns across your instance.

```bash
# List all smart campaigns
bash scripts/marketo.sh find_smart_campaigns

# Search by name
bash scripts/marketo.sh find_smart_campaigns --name "Lead Scoring"

# Filter by program
bash scripts/marketo.sh find_smart_campaigns --program-id 1234
```

**Returns:** Campaign ID, name, status, program association, trigger/batch info.

---

### 📂 Find Folders

Navigate your Marketo folder structure.

```bash
# List root folders
bash scripts/marketo.sh find_folders --root

# Get folder contents
bash scripts/marketo.sh find_folders --parent-id 5678

# Search by name
bash scripts/marketo.sh find_folders --name "Email Templates"
```

**Returns:** Folder ID, name, type, parent info.

---

## Real-World Use Cases

### Pre-Meeting Lead Research
```bash
# Before a sales call, get full context
bash scripts/marketo.sh search_leads --filter-type email --filter-values "prospect@company.com"
bash scripts/marketo.sh get_activities --lead-id 12345 --activity-types "10,11,2"
```

### Campaign Performance Check
```bash
# Find a program and its campaigns
bash scripts/marketo.sh find_programs --name "Product Launch"
bash scripts/marketo.sh find_smart_campaigns --program-id 1234
```

### Lead Data Enrichment
```bash
# Update leads with new data
bash scripts/marketo.sh update_lead --lookup-field email --lookup-value "user@example.com" --fields '{"industry":"SaaS","employeeCount":"500"}'
```

### Asset Discovery
```bash
# Find where assets live
bash scripts/marketo.sh find_folders --name "2026 Emails"
bash scripts/marketo.sh find_programs --name "Nurture"
```

---

## Output Format

All commands return JSON:

```json
{
  "success": true,
  "data": [...],
  "requestId": "abc123#def456"
}
```

On error:
```json
{
  "success": false,
  "error": "Error message",
  "requestId": "abc123#def456"
}
```

---

## API Limits

- **Daily calls:** 50,000
- **Rate limit:** 100 calls per 20 seconds
- **Lead queries:** Max 300 leads per request
- **Activity queries:** Max 300 records per page

---

See [SKILL.md](./SKILL.md) for full documentation.
