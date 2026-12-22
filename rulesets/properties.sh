#!/usr/bin/env bash
# Apply the organisation custom property schemas the rulesets depend on.
#
# Usage: rulesets/properties.sh [--execute]
#
# Without --execute this is a dry run: it prints the difference between each
# live property schema and rulesets/properties.json. Nothing is changed.
# Needs an organisation admin token (admin:org scope).
set -euo pipefail

ORG="Alien-Greys-Ltd"
FILE="$(dirname "$0")/properties.json"
EXECUTE="false"
if [[ "${1:-}" == "--execute" ]]; then
  EXECUTE="true"
fi

# Only apply what has been reviewed and merged: a clean checkout of origin/main.
git fetch --quiet origin main
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Working tree has uncommitted changes. Apply only from a clean checkout of main." >&2
  exit 1
fi
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
  echo "HEAD is not origin/main. Run: git switch main && git pull" >&2
  exit 1
fi

KEYS='{property_name, value_type, required, default_value, values_editable_by, description}'
COUNT=$(jq length "${FILE}")
for ((i = 0; i < COUNT; i++)); do
  WANT=$(jq -S ".[${i}] | ${KEYS}" "${FILE}")
  NAME=$(jq -r '.property_name' <<<"${WANT}")
  if LIVE=$(gh api "/orgs/${ORG}/properties/schema/${NAME}" 2>/dev/null); then
    echo "Property '${NAME}' exists. Difference (live -> file):"
    diff -u <(jq -S "${KEYS}" <<<"${LIVE}") <(echo "${WANT}") || true
  else
    echo "Property '${NAME}' does not exist. Would CREATE:"
    echo "${WANT}"
  fi
  if [[ "${EXECUTE}" == "true" ]]; then
    jq 'del(.property_name)' <<<"${WANT}" |
      gh api --method PUT "/orgs/${ORG}/properties/schema/${NAME}" --input - >/dev/null
    echo "Applied '${NAME}'."
  fi
done

if [[ "${EXECUTE}" != "true" ]]; then
  echo "Dry run only. Re-run with --execute to apply."
fi
