# Alien-Greys-Ltd organisation defaults

This repository holds settings and files shared by every repository in the
organisation.

| Path                     | Purpose                                                  |
| ------------------------ | -------------------------------------------------------- |
| [`rulesets/`](rulesets/) | Organisation rulesets, such as default branch protection |
| [`docs/adr/`](docs/adr/) | Decisions that affect the whole organisation             |

## Default community health files

These apply to every repository in the organisation that does not have its own
file of the same type:

| File                                                                   | Purpose                                         |
| ---------------------------------------------------------------------- | ----------------------------------------------- |
| [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md)                             | Contributor Covenant 2.1                        |
| [`CONTRIBUTING.md`](CONTRIBUTING.md)                                   | Issue, branch, commit and pull request workflow |
| [`SECURITY.md`](SECURITY.md)                                           | How to report a vulnerability privately         |
| [`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE/)                   | Issue forms; blank issues are disabled          |
| [`.github/pull_request_template.md`](.github/pull_request_template.md) | Pull request description                        |

A repository's own copy replaces the default for that type. A repository with
any file in its own `.github/ISSUE_TEMPLATE/` folder uses only its own issue
templates. CODEOWNERS cannot be set organisation-wide, so each repository keeps
its own.

This repository is public, as GitHub requires for default community health
files. Do not add secrets or private repository names.
