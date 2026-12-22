#!/usr/bin/env bash
# Report, for every active repository, what the organisation rulesets will do
# or are doing. Read-only: it changes nothing.
#
# Usage: rulesets/check.sh
#
# Columns:
#   exempt / lint-exempt  custom property values ("-" means not set, so the
#                         property default applies)
#   lint                  conclusion of "Lint code base" from GitHub Actions on
#                         the newest pull request into the default branch
#                         ("missing" means that pull request had no such run)
#   filters               "filtered" if a workflow defining the job limits its
#                         pull_request trigger by branches or paths
#   classic               classic protection as approvals/required contexts,
#                         "none", or "no access" without repository admin
#   rules                 rule types in force on the default branch
# Reading classic protection needs repository admin access, so run it as an
# organisation admin.
set -euo pipefail

ORG="Alien-Greys-Ltd"

printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' repo exempt lint-exempt lint filters classic rules
for REPO in $(gh repo list "${ORG}" --no-archived --limit 500 --json name --jq '.[].name' | sort); do
  BRANCH=$(gh api "/repos/${ORG}/${REPO}" --jq .default_branch)
  PROPS=$(gh api "/repos/${ORG}/${REPO}/properties/values")
  EXEMPT=$(jq -r '(.[] | select(.property_name == "ruleset-exempt") | .value) // "-"' <<<"${PROPS}")
  LINT_EXEMPT=$(jq -r '(.[] | select(.property_name == "lint-exempt") | .value) // "-"' <<<"${PROPS}")

  LINT="no pull requests"
  PR=$(gh pr list -R "${ORG}/${REPO}" --state all --base "${BRANCH}" --limit 1 --json number --jq '.[0].number // empty')
  if [[ -n "${PR}" ]]; then
    SHA=$(gh pr view "${PR}" -R "${ORG}/${REPO}" --json headRefOid --jq .headRefOid)
    LINT=$(gh api "/repos/${ORG}/${REPO}/commits/${SHA}/check-runs?per_page=100" --paginate \
      --jq '.check_runs[] | select(.name == "Lint code base" and .app.slug == "github-actions") | (.conclusion // "pending")' |
      sort -u | paste -sd, -)
    LINT="#${PR}:${LINT:-missing}"
  fi

  FILTERS="-"
  for WF in $(gh api "/repos/${ORG}/${REPO}/contents/.github/workflows?ref=${BRANCH}" --jq '.[].path' 2>/dev/null || true); do
    BODY=$(gh api "/repos/${ORG}/${REPO}/contents/${WF}?ref=${BRANCH}" --jq .content | base64 -d)
    if grep -qE 'name:[[:space:]]*Lint code base' <<<"${BODY}"; then
      FILTERS="none"
      if awk '/^[[:space:]]*pull_request:/{f=1;next} f&&/^[[:space:]]*[a-z_]+:[[:space:]]*$/&&!/branches|paths/{f=0} f&&/branches|paths/{found=1} END{exit !found}' <<<"${BODY}"; then
        FILTERS="filtered"
      fi
    fi
  done

  if CLASSIC=$(gh api "/repos/${ORG}/${REPO}/branches/${BRANCH}/protection" 2>/dev/null); then
    CLASSIC=$(jq -r '"\(.required_pull_request_reviews.required_approving_review_count // 0)/\((.required_status_checks.contexts // []) | join("+"))"' <<<"${CLASSIC}")
  elif grep -q 'Branch not protected' <<<"${CLASSIC}"; then
    CLASSIC="none"
  else
    CLASSIC="no access"
  fi
  RULES=$(gh api "/repos/${ORG}/${REPO}/rules/branches/${BRANCH}" --jq '[.[].type] | unique | join(",")')

  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${REPO}" "${EXEMPT}" "${LINT_EXEMPT}" "${LINT}" "${FILTERS}" "${CLASSIC}" "${RULES:-none}"
done
