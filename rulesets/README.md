# Organisation rulesets

Rulesets defined here apply across `Alien-Greys-Ltd` repositories. They replace
the per-repository setup workflow that used to live in the organisation's
repository template. See
[ADR 0001](../docs/adr/0001-org-rulesets-for-branch-protection.md) and
[ADR 0003](../docs/adr/0003-apply-ruleset-to-all-repositories.md).

The files here are the source of truth. Changes are reviewed by pull request,
then applied by an organisation admin:

| File                                         | What it defines                          | Applied with                     |
| -------------------------------------------- | ---------------------------------------- | -------------------------------- |
| [`default-branch.json`](default-branch.json) | Default branch protection ruleset        | [`apply.sh`](apply.sh)           |
| [`lint-check.json`](lint-check.json)         | Required lint check ruleset              | [`apply.sh`](apply.sh)           |
| [`properties.json`](properties.json)         | Custom properties the rulesets target on | [`properties.sh`](properties.sh) |

[`check.sh`](check.sh) reports, read-only, what the rulesets do to each
repository. Any change made in the GitHub UI is overwritten the next time the
files are applied.

## Default branch protection

`default-branch-protection` applies to the default branch of every repository
whose `ruleset-exempt` property is `false`:

| Rule                                  | Setting                                               |
| ------------------------------------- | ----------------------------------------------------- |
| Pull request before merging           | Required                                              |
| Approvals                             | 1                                                     |
| Code owner review                     | Required (where the repository has a CODEOWNERS file) |
| Stale approvals dismissed on new push | Yes                                                   |
| Approval of the most recent push      | Required (the last pusher cannot approve)             |
| Conversation resolution               | Required                                              |
| Merge method                          | Squash only                                           |
| Force push and branch deletion        | Blocked                                               |
| Bypass                                | Organisation admins, see below                        |

## Required lint check

`default-branch-lint-check` applies to the default branch of every repository
whose `lint-exempt` property is `false`. Pull requests must pass a check named
`Lint code base`, reported by the GitHub Actions app (integration ID 15368). A
status with the same name from any other source does not count. Branches do
not need to be up to date with the default branch before merging, and the
check is not enforced when a default branch is first created. See
[ADR 0002](../docs/adr/0002-require-lint-check.md).

It is a separate ruleset so that a repository with lint problems can be
exempted from the check while keeping its branch protection.

**Every repository this ruleset covers needs a workflow job named
`Lint code base` that runs on every pull request.** Without one, no pull
request in that repository can merge. New repositories are covered
automatically: create them from the organisation template, or include the
lint workflow in the first push, which the ruleset allows. Otherwise set
`lint-exempt` to `true` until the repository has one.

- Do not rename the job. Do not filter its `pull_request` trigger by `paths`;
  a skipped workflow never reports, so the pull request waits for ever. A
  `branches` filter strands stacked pull requests that are later retargeted
  to the default branch.
- CODEOWNERS must cover `.github/workflows/`. A pull request can change the
  workflow that reports the check, so the check is only as strong as the
  review of that change.
- Pull requests already open when the rule is applied need a new push before
  the check reports.

## Targeting

Both rulesets target a custom property, defined in
[`properties.json`](properties.json):

| Property         | Ruleset                     | Default |
| ---------------- | --------------------------- | ------- |
| `ruleset-exempt` | `default-branch-protection` | `false` |
| `lint-exempt`    | `default-branch-lint-check` | `false` |

Both properties are required and default to `false`, and repositories without
an explicit value inherit the default, so every existing and newly created
repository is covered. Only organisation actors can set them. An organisation
admin opts a repository out by setting a property to `true`.

- Prefer `lint-exempt` over `ruleset-exempt`: it keeps branch protection.
- Exemptions are temporary. Each needs an issue for the work that removes it.
- Properties are used instead of repository names to keep private repository
  names out of this public repository.

The rulesets were first piloted on repositories tagged with a `ruleset-pilot`
property, then extended to all repositories.

### Repositories that join later

- **Unarchived repositories** are covered at once. If one has no
  `Lint code base` job, set `lint-exempt` to `true` before unarchiving it, or
  make the first pull request the one that adds the lint workflow.
- **Repositories transferred in** inherit the defaults and are covered at once.
  Check them with `check.sh` straight after the transfer, and remove any
  classic protection they bring.
- **Forks of external projects** are covered, so syncing from upstream needs a
  pull request. Set `ruleset-exempt` to `true` on a fork that only mirrors
  upstream.

### Admin bypass

Organisation admins have `pull_request` bypass on both rulesets. They cannot
push directly to a default branch, but they can merge a pull request,
including their own, without an approval, resolved conversations or a passing
lint check. This is kept for urgent fixes. It is an accepted risk (see the
ADRs): review bypass events in the organisation audit log, and keep
automation accounts out of the organisation admin role.

### What the rulesets cannot enforce

These depend on organisation settings and team membership, not on the
rulesets:

- **Who counts as an approver.** Any account with write access can approve.
  Code owner review limits this to the CODEOWNERS team, so automation accounts
  must not be members of a team named in CODEOWNERS. A team with one human
  member cannot approve that member's own pull requests, so those need
  another member or an admin bypass.
- **Actions approving pull requests.** Keep "Allow GitHub Actions to create
  and approve pull requests" turned off under **Organisation settings >
  Actions > General**.

### Classic branch protection

Rulesets and classic branch protection both apply, and the stricter setting
wins. A repository that still has classic protection requiring 2 approvals,
or an old required status check that no longer reports, stays blocked. The
`classic` column of `check.sh` shows it. For each repository that has it, a
repository admin should:

1. Save the current classic protection somewhere private:
   `gh api /repos/Alien-Greys-Ltd/<repo>/branches/<branch>/protection`.
2. Move any required status checks that are still wanted into a repository
   ruleset. Drop checks from tools no longer in use.
3. Remove the classic protection once the org rulesets are confirmed in force.

## Applying

Run as an organisation admin, with `admin:org` scope
(`gh auth refresh -h github.com -s admin:org`), from a clean checkout of
`main`. Every script except `check.sh` is a dry run unless given `--execute`.

1. Create or update the custom properties. Preview, then apply:

   ```bash
   rulesets/properties.sh
   rulesets/properties.sh --execute
   ```

2. Mark repositories that must not be covered yet:

   ```bash
   gh api --method PATCH /orgs/Alien-Greys-Ltd/properties/values --input - <<'EOF'
   {
     "repository_names": ["<repo>"],
     "properties": [{ "property_name": "lint-exempt", "value": "true" }]
   }
   EOF
   ```

3. Check every repository before applying:

   ```bash
   rulesets/check.sh | column -t -s $'\t'
   ```

   For every repository that is not `lint-exempt`, the `lint` column must show
   `success`. `missing` or `failure` means its pull requests will be blocked:
   fix it or exempt it first. `no pull requests` needs a manual check that the
   repository has the job. Deal with any `classic` protection that requires
   more than 1 approval or an old status check.

4. Apply the lint ruleset first, then the protection ruleset, so the lint check
   is never missing in between. Preview each, then apply:

   ```bash
   rulesets/apply.sh rulesets/lint-check.json
   rulesets/apply.sh rulesets/lint-check.json --execute
   rulesets/apply.sh rulesets/default-branch.json
   rulesets/apply.sh rulesets/default-branch.json --execute
   ```

   The preview shows whether a ruleset would be created or replaced, and the
   difference from the live version. Fields that GitHub adds with default
   values can appear in the difference; they are harmless.

5. [Verify](#verifying) straight away.

6. Once verified, delete the retired pilot property:

   ```bash
   gh api --method DELETE /orgs/Alien-Greys-Ltd/properties/schema/ruleset-pilot
   ```

## Verifying

```bash
rulesets/check.sh | column -t -s $'\t'
```

The `rules` column shows the rule types in force on each default branch:

- `deletion`, `non_fast_forward` and `pull_request` on every repository that
  is not `ruleset-exempt`;
- `required_status_checks` as well on every repository that is not
  `lint-exempt`;
- none of these from the org rulesets on an exempt repository.

Check a repository that was never in the pilot, and create a scratch
repository to confirm new repositories are covered, then delete it.

## Rolling back

- **One repository:** set its `lint-exempt` or `ruleset-exempt` property to
  `true`.
- **Every repository:** set `"enforcement": "disabled"` in the file, merge,
  and apply. Repositories whose classic protection was removed are then
  unprotected, so restore it from the saved copy if the pause will be long.
- **Repositories not covered after applying** (the `rules` column is empty
  where it should not be): set the property explicitly, which needs no pull
  request:

  ```bash
  gh api --method PATCH /orgs/Alien-Greys-Ltd/properties/values --input - <<'EOF'
  {
    "repository_names": ["<repo>", "<repo>"],
    "properties": [
      { "property_name": "ruleset-exempt", "value": "false" },
      { "property_name": "lint-exempt", "value": "false" }
    ]
  }
  EOF
  ```

## Per-repository settings not covered by rulesets

Rulesets do not control these, so a repository admin sets them:

```bash
gh api --method PATCH /repos/Alien-Greys-Ltd/<repo> \
  -F delete_branch_on_merge=true \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false
```

Disabling the other merge methods is optional, since the ruleset allows only
squash merges, but it stops the merge button offering methods that the ruleset
will then refuse.
