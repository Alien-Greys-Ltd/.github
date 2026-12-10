# Contributing

This guide applies to every Alien-Greys-Ltd repository that does not have its
own `CONTRIBUTING.md`. A repository's `README.md` or `CLAUDE.md` may add
project-specific steps.

## Before you start

- Every change starts with an issue, including small fixes and documentation.
  The title says what is changing and why.
- An issue with an assignee belongs to that person. Assign yourself before you
  start, and ask before working on an issue assigned to someone else.
- For anything beyond a trivial fix, post a short plan on the issue first:
  the approach, the files affected, how you will test it, and the risks.

## Branches and commits

- Branch from the latest `origin/main`, named
  `issue-<number>-<short-description>`, for example
  `issue-42-update-opensearch-instance-type`.
- Use [Conventional Commits](https://www.conventionalcommits.org/):
  `feat:`, `fix:`, `chore:`, `docs:` or `refactor:`, with a subject under 72
  characters. Explain why in the body for anything non-trivial.

## Decisions and documentation

- Record an architecture decision record (ADR) when a change introduces a
  significant dependency, chooses between technologies, changes a security
  boundary or reverses an earlier decision. Use the repository's decision log,
  usually `docs/adr/`.
- Update any documentation that the change makes wrong, in the same branch.

## Checks before a pull request

- Run [SuperLinter](https://github.com/super-linter/super-linter) locally and
  fix every error.
- Run the Codacy analysis CLI on the changed files and fix any new high or
  critical findings.
- Review your own diff before asking anyone else to.

## Pull requests

- Open the pull request from your issue branch into `main` and complete the
  template, including `Closes #<issue>`.
- One approval is required, from the code owners where the repository has a
  `CODEOWNERS` file. Resolve every conversation before merging.
- Pull requests are squash merged, so the title becomes the commit message on
  `main`. Write it as a conventional commit.

## Code of conduct

Everyone taking part is expected to follow the
[code of conduct](CODE_OF_CONDUCT.md).
