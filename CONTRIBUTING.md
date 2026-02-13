# Contributing to RevOps ClawdBot Skills

## Adding a New Skill

1. Create a new directory under `skills/` with a descriptive name:
   ```
   skills/your-skill-name/
   ```

2. Add a `SKILL.md` file that documents:
   - What the skill does
   - Required dependencies or setup
   - Configuration options
   - Example usage and commands
   - Any limitations or gotchas

3. Include any necessary implementation files (scripts, configs, etc.)

## Skill Structure

```
skills/your-skill-name/
├── SKILL.md           # Required: Documentation
├── setup.sh           # Optional: Setup/installation script
├── config.example.json # Optional: Example configuration
└── ...                # Implementation files
```

## SKILL.md Template

```markdown
# Skill Name

Brief description of what this skill does.

## Dependencies

- List any required tools, packages, or services

## Setup

Step-by-step setup instructions.

## Usage

\`\`\`bash
# Example commands
\`\`\`

## Configuration

| Option | Description | Default |
|--------|-------------|---------|
| ... | ... | ... |

## Notes

Any additional context, limitations, or tips.
```

## Code Review

All contributions should be reviewed before merging. Open a PR and request review from the RevOps team.

## Questions?

Reach out in the RevOps Slack channel or open an issue.
