#!/usr/bin/env bash
# Apply an organisation ruleset from its reviewed JSON definition.
#
# Usage: rulesets/apply.sh <ruleset.json> [--execute]
#
# Without --execute this is a dry run: it reads the live ruleset and prints the
# difference from the file. Nothing is changed. Reading org rulesets needs an
# organisation admin token (admin:org scope), so run it as the admin who will
# apply the change.
set -euo pipefail

ORG="Alien-Greys-Ltd"
FILE="${1:-}"
EXECUTE="false"
if [[ "${2:-}" == "--execute" ]]; then
  EXECUTE="true"
fi

if [[ -z "${FILE}" || ! -f "${FILE}" ]]; then
  echo "Usage: $0 <ruleset.json> [--execute]" >&2
  exit 2
fi

NAME=$(jq -er '.name' "${FILE}")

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

IDS=$(gh api --paginate "/orgs/${ORG}/rulesets" --jq ".[] | select(.name == \"${NAME}\") | .id")
COUNT=$(printf '%s' "${IDS}" | grep -c . || true)

if [[ "${COUNT}" -gt 1 ]]; then
  echo "Found ${COUNT} rulesets named '${NAME}' (ids: ${IDS//$'\n'/ }). Resolve this by hand." >&2
  exit 1
fi

KEYS='{name, target, enforcement, bypass_actors, conditions, rules}'
if [[ "${COUNT}" -eq 0 ]]; then
  echo "No live ruleset named '${NAME}'. Would CREATE it from ${FILE}:"
  jq -S "${KEYS}" "${FILE}"
  METHOD="POST"
  ENDPOINT="/orgs/${ORG}/rulesets"
else
  ID="${IDS}"
  echo "Live ruleset '${NAME}' has id ${ID}. Would REPLACE it. Difference (live -> file):"
  diff -u \
    <(gh api "/orgs/${ORG}/rulesets/${ID}" --jq "${KEYS}" | jq -S .) \
    <(jq -S "${KEYS}" "${FILE}") || true
  METHOD="PUT"
  ENDPOINT="/orgs/${ORG}/rulesets/${ID}"
fi

if [[ "${EXECUTE}" != "true" ]]; then
  echo
  echo "Dry run only. Re-run with --execute to ${METHOD} ${ENDPOINT}."
  exit 0
fi

gh api --method "${METHOD}" "${ENDPOINT}" --input "${FILE}" --jq '{id, name, enforcement}'
