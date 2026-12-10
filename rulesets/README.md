# Organisation rulesets

Rulesets defined here apply across `Alien-Greys-Ltd` repositories. They replace
the per-repository setup workflow that used to live in the organisation's
repository template. See
[ADR 0001](../docs/adr/0001-org-rulesets-for-branch-protection.md).

The JSON files are the source of truth. Changes are reviewed by pull request,
then applied by an organisation admin with [`apply.sh`](apply.sh). Any change
made in the GitHub UI is overwritten the next time the file is applied.

## Default branch protection

[`default-branch.json`](default-branch.json) applies to the default branch of
each targeted repository:

| Rule                                  | Setting                                               |
| ------------------------------------- | ----------------------------------------------------- |
| Pull request before merging           | Required                                              |
| Approvals                             | 1                                                     |
| Code owner review                     | Required (where the repository has a CODEOWNERS file) |
| Stale approvals dismissed on new push | Yes                                                   |
| Approval of the most recent push      | Required (the last pusher cannot approve)             |
| Conversation resolution               | Required                                              |
| Merge method                          | Squash only                                           |
| Required status check                 | `Lint code base` from GitHub Actions                  |
| Force push and branch deletion        | Blocked                                               |
| Bypass                                | Organisation admins, see below                        |

### Required lint check

Pull requests must pass a check named `Lint code base`, reported by the
GitHub Actions app (integration ID 15368). A status with the same name from
any other source does not count. Branches do not need to be up to date with
the default branch before merging, and the check is not enforced when a
default branch is first created. See
[ADR 0002](../docs/adr/0002-require-lint-check.md).

**Before tagging a repository `ruleset-pilot`, make sure it has a workflow
job named `Lint code base` that runs on every pull request.** Without one,
no pull request in that repository can merge.

- Repositories created from the organisation template after the job was
  named (generic-template#18) have it. Older ones must rename their job.
- Do not filter the `pull_request` trigger by `paths` or `branches`. A
  skipped workflow never reports, so the pull request waits for ever. A
  `branches` filter also strands stacked pull requests that are later
  retargeted to the default branch.
- CODEOWNERS must cover `.github/workflows/`. A pull request can change the
  workflow that reports the check, so the check is only as strong as the
  review of that change.
- Pull requests already open when the rule is applied need a new push before
  the check reports.

### Admin bypass

Organisation admins have `pull_request` bypass. They cannot push directly to a
default branch, but they can merge a pull request, including their own,
without an approval or resolved conversations. This is kept for urgent fixes.
It is an accepted risk (see the ADR): review bypass events in the
organisation audit log, and keep automation accounts out of the organisation
admin role.

### What the ruleset cannot enforce

These depend on organisation settings and team membership, not on the
ruleset:

- **Who counts as an approver.** Any account with write access can approve.
  Code owner review limits this to the CODEOWNERS team, so automation accounts
  must not be members of a team named in CODEOWNERS.
- **Actions approving pull requests.** Keep "Allow GitHub Actions to create
  and approve pull requests" turned off under **Organisation settings >
  Actions > General**.

### Targeting

Phase 1 (pilot): repositories whose custom property `ruleset-pilot` is `true`.
Using a property rather than repository names keeps private repository names
out of this public file. Repositories without the property, including newly
created ones, are not protected by this ruleset until they are tagged.

Phase 2: once the pilot is proven, target all repositories and opt out by
exception, using a `ruleset-exempt` property rather than repository names.
Confirm the exact condition shape against the API when making that change,
then retire `ruleset-pilot`.

### Classic branch protection

Rulesets and classic branch protection both apply, and the stricter setting
wins. A pilot repository that still has classic protection requiring 2
approvals keeps requiring 2. For each pilot repository, a repository admin
should:

1. Save the current classic protection somewhere private:
   `gh api /repos/Alien-Greys-Ltd/<repo>/branches/<branch>/protection`.
2. Move any required status checks into a repository ruleset.
3. Remove the classic protection once the org ruleset is confirmed in force.

## Applying

Run as an organisation admin, with `admin:org` scope
(`gh auth refresh -h github.com -s admin:org`), from a clean checkout of
`main`.

1. Create the custom property (once). Only organisation actors may set it:

   ```bash
   gh api --method PUT /orgs/Alien-Greys-Ltd/properties/schema/ruleset-pilot \
     -f value_type=true_false \
     -f values_editable_by=org_actors \
     -f description="Repository is in the org ruleset pilot"
   ```

2. Tag each pilot repository:

   ```bash
   gh api --method PATCH /orgs/Alien-Greys-Ltd/properties/values --input - <<'EOF'
   {
     "repository_names": ["<repo>", ".github"],
     "properties": [{ "property_name": "ruleset-pilot", "value": "true" }]
   }
   EOF
   ```

3. Check that every pilot repository reports the lint check. Each line
   should show `Lint code base` from `github-actions` on a recent pull
   request:

   ```bash
   for r in $(gh api /orgs/Alien-Greys-Ltd/properties/values --paginate \
       --jq '.[] | select(any(.properties[]; .property_name == "ruleset-pilot" and .value == "true")) | .repository_name'); do
     pr=$(gh pr list -R "Alien-Greys-Ltd/$r" --state all --limit 1 --json number --jq '.[0].number')
     [ -z "$pr" ] && { echo "$r: no pull requests"; continue; }
     sha=$(gh pr view "$pr" -R "Alien-Greys-Ltd/$r" --json headRefOid --jq .headRefOid)
     echo "$r: $(gh api "/repos/Alien-Greys-Ltd/$r/commits/$sha/check-runs" \
       --jq '[.check_runs[] | select(.name == "Lint code base") | .app.slug] | unique | join(",")')"
   done
   ```

4. Preview the change. This is a dry run that changes nothing:

   ```bash
   rulesets/apply.sh rulesets/default-branch.json
   ```

   It shows whether the ruleset would be created or replaced, and the
   difference from the live version. Fields that GitHub adds with default
   values can appear in the difference; they are harmless.

5. Apply it:

   ```bash
   rulesets/apply.sh rulesets/default-branch.json --execute
   ```

## Verifying

On a pilot repository, the rules in force on the default branch should include
`pull_request`, `deletion`, `non_fast_forward` and `required_status_checks`,
with this ruleset's ID:

```bash
BRANCH=$(gh api /repos/Alien-Greys-Ltd/<repo> --jq .default_branch)
gh api "/repos/Alien-Greys-Ltd/<repo>/rules/branches/${BRANCH}" \
  --jq '.[] | [.type, .ruleset_id] | @tsv'
```

Run the same command on a repository outside the pilot to confirm it is not
affected.

## Rolling back

- One repository: set its `ruleset-pilot` property to `false` (phase 1), or
  mark it exempt (phase 2).
- Every repository: set `"enforcement": "disabled"` in the file, merge, and
  apply. Repositories whose classic protection was removed are then
  unprotected, so restore it from the saved copy if the pause will be long.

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
