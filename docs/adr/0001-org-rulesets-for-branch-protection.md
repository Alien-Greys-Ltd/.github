# 0001. Organisation rulesets for default branch protection

- Status: Accepted
- Date: 2026-12-09
- Issue: Alien-Greys-Ltd/.github#1

## Context

Branch protection was applied to each new repository by a setup workflow in
the organisation's repository template. The workflow called the classic branch
protection API using GitHub App credentials stored as secrets. This had several
problems:

- It ran once per repository, so settings drifted and existing repositories
  never received changes.
- It needed GitHub App secrets in every repository that used it.
- It had defects: the "already done" check did not stop later steps, and it
  pushed a marker file to the branch it had just protected.

The organisation is on the GitHub Team plan, which supports organisation-level
repository rulesets. Evaluate (dry-run) enforcement needs GitHub Enterprise,
so a pilot group stands in for it.

We also want to reduce the required approvals from 2 to 1. Two approvals
regularly blocked merges in a small team.

## Decision

Protect default branches with one organisation ruleset, defined as JSON in
`rulesets/default-branch.json` in this repository, changed by pull request and
applied by an organisation admin with `rulesets/apply.sh`.

- Require a pull request with 1 approval, code owner review, approval of the
  most recent push, and resolved conversations. Dismiss stale approvals.
- Allow squash merges only. Block force pushes and deletion.
- Give organisation admins `pull_request` bypass: no direct pushes, but an
  admin can merge a pull request without approval in an emergency.
- Roll out in two phases: first repositories tagged with the `ruleset-pilot`
  custom property, then all repositories with a property-based opt-out.
- Target by custom property rather than repository name, because this
  repository is public and must not list private repository names.

## Consequences

- Protection is defined in one place and changes reach every targeted
  repository at once.
- The setup workflow, its branch protection file and the GitHub App secrets
  can be removed from the template.
- Applying or changing the ruleset needs an organisation admin. Automation
  accounts are not given `admin:org`.
- The ruleset settings are public. They contain no secrets.

Accepted risks, to be reviewed after the pilot:

- **One approval.** A single reviewer can approve any change. Code owner
  review keeps that reviewer within the owning team, so automation accounts
  must not be members of teams named in CODEOWNERS, and GitHub Actions must
  not be allowed to approve pull requests. Neither is enforced by the ruleset.
- **Admin bypass.** An organisation admin can merge their own pull request
  unreviewed. Bypass events should be checked in the audit log.
- **Status checks are not required org-wide**, because they differ between
  repositories. SuperLinter and Codacy are therefore not a hard gate unless a
  repository adds its own ruleset for them. Partly superseded by
  [ADR 0002](0002-require-lint-check.md), which requires the SuperLinter check
  only.
- **Phase 1 gap.** Repositories outside the pilot, including new ones, have no
  protection from this ruleset until tagged. Closed by
  [ADR 0003](0003-apply-ruleset-to-all-repositories.md).
- **Classic protection stacks with rulesets** and the stricter setting wins.
  Pilot repositories must have classic protection exported and removed before
  the 1-approval rule takes effect.
- **Conversation resolution** also counts threads opened by automated
  reviewers, which may slow merges if they comment heavily.
- Rulesets do not cover delete-head-branch-on-merge or which merge buttons are
  shown. These remain per-repository settings.
