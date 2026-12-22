# 0003. Apply the default branch ruleset to all repositories

- Status: Accepted
- Date: 2026-12-22
- Issue: Alien-Greys-Ltd/.github#7

## Context

[ADR 0001](0001-org-rulesets-for-branch-protection.md) introduced the
`default-branch-protection` ruleset in two phases: a pilot on repositories
tagged with the `ruleset-pilot` property, then all repositories with opt-out
by exception. The pilot covered five repositories, including the organisation
template and the `.github` repository, and ran without problems. The required
lint check from [ADR 0002](0002-require-lint-check.md) worked on all of them.

During the pilot, any repository not tagged, including every new one, had no
protection from the ruleset.

## Decision

Cover every repository, with opt-out by exception, and split the ruleset in
two so that opting out of the lint check does not remove branch protection:

| Ruleset                     | Rules                                              | Covers repositories where   |
| --------------------------- | -------------------------------------------------- | --------------------------- |
| `default-branch-protection` | Pull request, approvals, no force push or deletion | `ruleset-exempt` is `false` |
| `default-branch-lint-check` | Required `Lint code base` check                    | `lint-exempt` is `false`    |

- Both properties are required, default to `false`, and only organisation
  actors may set them. GitHub applies the default to every repository without
  an explicit value, so existing and new repositories are covered without
  anyone having to tag them.
- An organisation admin opts a repository out by setting a property to
  `true`. Exemptions are temporary and each needs an issue for the work that
  removes it. Lint problems are handled with `lint-exempt`, which keeps branch
  protection.
- The conditions include the property value `false`, rather than excluding
  `true` with an empty include list. The API documentation does not say what
  an empty `include` matches.
- The property schemas are kept in `rulesets/properties.json` and applied with
  a dry-run-first script, like the rulesets, so changes to them are reviewed.
- `ruleset-pilot` is deleted once the change is verified.

Alternatives considered:

- A `repository_name` condition with `~ALL` and an exclude list. Rejected
  because exclusions would put private repository names into this public
  repository.
- One ruleset with one exemption property. Rejected because exempting a
  repository for lint debt would also remove its branch protection.

## Consequences

- New repositories are protected from creation. A repository created without
  a `Lint code base` job can still receive its first push, because the check
  is not enforced on branch creation, but no pull request can merge until the
  job exists or the repository is marked `lint-exempt`.
- Unarchived, transferred and forked repositories are covered as soon as they
  join. [`rulesets/README.md`](../../rulesets/README.md) says how to
  handle each.
- Classic branch protection on newly covered repositories stacks with the
  rulesets, so it must be exported and removed for the single-approval rule
  to take effect.
- If a property default were removed or changed, every repository without an
  explicit value would drop out of its ruleset. `check.sh` shows coverage per
  repository, and setting the value explicitly restores it without a pull
  request.
- Exempt repositories have no protection from the ruleset they are exempt
  from. Review the exemption list when reviewing the audit log.
