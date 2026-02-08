#!/usr/bin/env bash
# Session start hook for team-orchestrator plugin
# Reads .claude.md from the project root and injects it + orchestrating-work skill as context

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Read the orchestrating-work skill
SKILL_FILE="${PLUGIN_ROOT}/skills/orchestrating-work/SKILL.md"
SKILL_CONTENT=""
if [ -f "$SKILL_FILE" ]; then
    SKILL_CONTENT=$(cat "$SKILL_FILE")
fi

# Read .claude.md from the current working directory (project root)
CLAUDE_MD=""
if [ -f ".claude.md" ]; then
    CLAUDE_MD=$(cat ".claude.md")
fi

# Escape content for JSON
escape_json() {
    local input="$1"
    # Use python for reliable JSON escaping, fall back to sed
    if command -v python3 &>/dev/null; then
        python3 -c "import json,sys; print(json.dumps(sys.stdin.read()))" <<< "$input" | sed 's/^"//;s/"$//'
    else
        echo "$input" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\t/\\t/g' | tr '\n' '\\' | sed 's/\\/\\n/g'
    fi
}

ESCAPED_SKILL=$(escape_json "$SKILL_CONTENT")
ESCAPED_CLAUDE_MD=$(escape_json "$CLAUDE_MD")

# Build the context message
CONTEXT="[TEAM ORCHESTRATOR - EXTREMELY IMPORTANT]\n\nYou have the team-orchestrator plugin installed. When facing tasks that could benefit from parallel work, use the team-orchestrator:orchestrating-work skill to decide between subagents and agent teams.\n\nAvailable team patterns:\n- team-orchestrator:research-and-review — parallel investigation with adversarial review\n- team-orchestrator:feature-development — independent module development\n- team-orchestrator:competing-hypotheses — adversarial debugging\n- team-orchestrator:cross-layer-collaboration — frontend/backend/test coordination\n- team-orchestrator:session-reflection — end-of-session learning capture\n\nRole pool (agents/): coordinator, architect, reviewer, researcher, implementer, debugger, finisher, integrator, devil-advocate"

if [ -n "$CLAUDE_MD" ]; then
    CONTEXT="${CONTEXT}\n\n--- SESSION LEARNINGS FROM .claude.md ---\n${ESCAPED_CLAUDE_MD}\n--- END SESSION LEARNINGS ---\n\nREAD THE ABOVE SESSION LEARNINGS. They contain past mistakes, instruction pitfalls, and effective methods. Apply preventive rules proactively."
fi

# Output as JSON for the hook system
cat << HOOKEOF
{
  "additionalContext": "${CONTEXT}"
}
HOOKEOF
