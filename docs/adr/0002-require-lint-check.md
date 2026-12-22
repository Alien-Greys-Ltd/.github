# 0002. Require the lint check on default branches

- Status: Accepted
- Date: 2026-12-10
- Issue: Alien-Greys-Ltd/.github#5

## Context

Repositories run SuperLinter in a GitHub Actions job named `Lint code base`.
The result was advisory: a pull request with lint failures could still be
merged. The check has run on pull requests in a pilot repository for some time,
including Dependabot pull requests, without false failures.

The default branch ruleset from [ADR 0001](0001-org-rulesets-for-branch-protection.md)
can require status checks across every targeted repository. ADR 0001 accepted
that no status check was required org-wide, because checks differ between
repositories. That reasoning still holds for other checks. It does not hold
for this one, because every repository can run the same SuperLinter job under
the same name. This decision supersedes that part of ADR 0001.

## Decision

Add a `required_status_checks` rule to the `default-branch-protection` ruleset:

- Context `Lint code base`, limited to the GitHub Actions app (integration ID
  15368), so that a commit status posted by another app or token with the same
  name cannot satisfy it.
- Branches need not be up to date before merging. With squash merges and a
  single approver, requiring it mostly adds rebase churn.
- The check is not enforced when a default branch is first created, so the
  first push to an empty repository is not refused.
- This repository gets its own lint workflow, because it is in the pilot.
  Being public, it posts no per-linter statuses and its job token is read-only.

## Consequences

- A repository must have a `Lint code base` job running on every pull request
  before it is targeted by the ruleset. Otherwise none of its pull requests can
  merge. This is now a precondition for a repository being covered by the
  ruleset. ADR 0003 moves the check into its own ruleset, with a separate
  `lint-exempt` opt-out.
- The job name is part of the contract. Renaming it in any repository blocks
  that repository's pull requests until the ruleset is changed to match.
- The check proves that an Actions job with that name passed, not that it ran
  SuperLinter. A pull request can change the workflow itself, so the check is
  only as strong as review of workflow changes. Each repository's CODEOWNERS
  must cover `.github/workflows/`. A ruleset `workflows` rule or a required
  workflow would close this gap, but is not needed for the pilot.
- A broken or unavailable SuperLinter blocks merges across the organisation.
  The most likely cause is a SuperLinter upgrade that adds or tightens rules.
  Actions are pinned to commit SHAs, so upgrades arrive only through reviewed
  Dependabot pull requests, which must pass the full lint before merging.
  Organisation admins can still merge through their pull request bypass while
  a breakage is fixed.
- Other checks, such as Codacy, are not required yet. They can be added to the
  same rule later.
