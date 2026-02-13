# Changelog

All notable changes to this skill will be documented in this file.

## [1.1.0] - 2026-02-06

### Added
- `describe_leads` command - List/search available lead fields
  - Use `--search "term"` for fuzzy matching on displayName or API name
  - Useful for debugging when you need exact API field names
  - Example: `describe_leads --search "handoff"` returns all handoff-related fields

## [1.0.1] - 2026-02-05

### Fixed
- `update_lead --id` now correctly sets `lookupField: "id"` in API payload
  - Previously failed with "Field 'id' not allowed" error
  - Both `--id` and `--lookup-field` update methods now work correctly

### Tested (Live API)
All commands verified working against Telnyx Marketo instance:
- ✅ Authentication (token retrieval)
- ✅ `search_leads` - Found tyron@telnyx.com → lead ID 7315607
- ✅ `get_activities` - NL types work ("visit webpage" resolves correctly)
- ✅ `find_programs` - Returned 200+ programs
- ✅ `find_folders` - Works (returns all folders; name filter is contains-match)
- ✅ `find_smart_campaigns` - Returned 200+ campaigns
- ✅ `update_lead --id` - Successfully updated lead 7315607
- ✅ `update_lead --lookup-field email` - Also works correctly

## [1.0.0] - 2026-02-05

### Added
- Initial release
- `search_leads` - Search leads by email, ID, or custom fields
- `update_lead` - Update lead fields by ID or lookup field
- `get_activities` - Get lead activity history with type filtering
- `get_activity_types` - List all activity types with IDs
- Natural language activity type resolution (`--types "form, email"`)
- `find_programs` - Find programs by name or type
- `find_smart_campaigns` - Find smart campaigns by name or program
- `find_folders` - Browse folder hierarchy
- `test.sh` - Connection validation script
