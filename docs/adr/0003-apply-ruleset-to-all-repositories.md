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

Target every repository whose `ruleset-exempt` custom property is `false`.

- The property is required, defaults to `false`, and only organisation
  actors may set it. GitHub applies the default to every repository without an
  explicit value, so existing and new repositories are covered without anyone
  having to tag them.
- An organisation admin opts a repository out by setting the property to
  `true`. Exemptions are temporary and each needs an issue for the work that
  removes it, such as adding a lint workflow or fixing existing lint debt.
- The condition includes `ruleset-exempt` = `false`, rather than excluding
  `true` with an empty include list. The API documentation does not say what
  an empty `include` matches.
- `ruleset-pilot` is deleted once the change is verified.

Alternative considered: a `repository_name` condition with `~ALL` and an
exclude list. Rejected because exclusions would put private repository names
into this public repository.

## Consequences

- New repositories are protected from creation. A repository created without
  a `Lint code base` job can still receive its first push, because the check
  is not enforced on branch creation, but no pull request can merge until the
  job exists. Creating from the organisation template avoids this.
- Classic branch protection on newly covered repositories stacks with the
  ruleset, so it must be exported and removed for the single-approval rule to
  take effect.
- If the property default were removed or changed, every repository without an
  explicit value would drop out of the ruleset. Changing the property is an
  organisation admin action and must go through this repository first.
- Exempt repositories have no protection from this ruleset. Review the
  exemption list when reviewing the audit log.
