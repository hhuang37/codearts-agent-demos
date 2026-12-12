# req-flow Config (`reqflow.config.json`)

Placed at the repository root by the customer. It holds IDs only — **never credentials**. Credentials live in a KooCLI profile created with `hcloud configure` (AK/SK, region); the config only names the profile.

```json
{
  "mode": "real",
  "cli": {
    "profile": "default",
    "region": "cn-north-4"
  },
  "req": {
    "project_id": "<CodeArts project ID, 32 hex chars>",
    "root_type": "auto",
    "tracker_ids": { "epic": 5, "feature": 6, "story": 7, "task": 2, "bug": 3 },
    "status_done_id": 3
  },
  "repo": {
    "repository_id": "<CodeArts Repo repository ID>",
    "git_url": "<https or ssh clone URL>",
    "default_branch": "master"
  },
  "dev": {
    "local_check": "npm test"
  },
  "check": {
    "task_id": "<CodeArts Check task ID>",
    "block_severity": "major",
    "max_fix_rounds": 3
  },
  "testplan": {
    "enabled": false,
    "plan_id": ""
  },
  "pipeline": {
    "id": "<CodeArts Pipeline ID>",
    "params": {}
  }
}
```

## Field Notes

| Field | Required in phase | Notes |
|---|---|---|
| `mode` | all | `real` or `mock`. `mock` ignores everything else except `repo.default_branch`. |
| `cli.profile`, `cli.region` | all (real) | Passed as `--cli-profile` / `--cli-region` on every `hcloud` call. |
| `req.project_id` | 1, 2, 3, 5 | The CodeArts project (the 32-char ID in the project URL). Most CodeArts APIs take this as `project_id`. |
| `req.root_type` | 1 | `auto` (Agent picks Epic or Feature), `epic`, or `feature`. |
| `req.tracker_ids` | 1, 2 | Work item type IDs. Defaults shown are CodeArts Req Scrum defaults; confirm with the project's settings and override if they differ. |
| `req.status_done_id` | 5 | Status ID for "Done/Closed" in this project. |
| `repo.repository_id` | 3, 5 | Used by Repo API calls (MR create/merge). |
| `repo.git_url`, `repo.default_branch` | 3, 5 | git operations use the developer's existing git credentials. |
| `dev.local_check` | 3 | Optional fast local command run before pushing; empty = skip. |
| `check.task_id` | 4 | An existing CodeArts Check task bound to the repository. |
| `check.block_severity` | 4 | `critical` \| `major` \| `minor` \| `suggestion`; findings at or above it block. |
| `testplan.enabled`, `plan_id` | 4 | Optional. When disabled, tests are left to the pipeline's test stage and the report says so. |
| `pipeline.id`, `pipeline.params` | 5 | The pipeline that builds, tests and deploys `default_branch`. `params` are passed as run variables. |

## Missing Config

When a field needed by the current phase is missing, print the missing field names with a one-line hint on where to find each value in the CodeArts console, and stop. Do not create resources (projects, repositories, check tasks, pipelines) on the customer's behalf.
