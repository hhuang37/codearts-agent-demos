# req-flow CodeArts Command Reference (real mode)

All external actions run through Huawei Cloud KooCLI (`hcloud`) and git. This file maps every flow action to a command.

> **Status of this file:** the service names and operations below were verified against KooCLI `7.3.12` using `hcloud <Service> --help`. `VERIFIED` = confirmed to exist; `ASSUMED` = still run `--help` before first use. If an operation or parameter is missing, list the real ones with `hcloud <Service> --help` and use the closest match (or the fallback in Gaps), and tell the user which one you used. Never claim a call succeeded without its output.

## KooCLI Basics

```bash
hcloud version
hcloud configure list                        # profiles; credentials are never printed by req-flow
hcloud <Service> --help                      # list operations of a service
hcloud <Service> <Operation> --help          # parameters of an operation
```

Common flags appended to every call (values from `reqflow.config.json`):

```
--cli-profile=<cli.profile> --cli-region=<cli.region> --cli-output=json
```

- Path/query/body parameters are passed as `--name=value`; nested body fields as `--parent.child=value`; array elements as `--list.1=value`.
- For larger bodies, write a temporary JSON file and pass `--cli-jsonInput=<file>`; delete the file afterwards. Never put credentials in it.
- `--cli-query="<JMESPath>"` extracts fields (e.g. `--cli-query="id"`).
- Non-zero exit or a JSON body with `error_code`/`error_msg` = failure. Show `error_code`, `error_msg` and the operation name.

## Service Map

| CodeArts product | KooCLI service | Used in phases |
|---|---|---|
| CodeArts Req | `ProjectMan` | 1, 2, 3 (read), 5 (status) |
| CodeArts Repo | `CodeArtsRepo` | 3, 5 |
| CodeArts Check | `CodeArtsCheck` | 4 |
| CodeArts TestPlan | `CloudTest` | 4 (optional) |
| CodeArts Pipeline | `CodeArtsPipeline` | 5, status |

## CodeArts Req — `ProjectMan`

`<P>` = `req.project_id`. Work item = "issue" in the API.

| Action | Operation | Key parameters | Status |
|---|---|---|---|
| Create work item (root or child) | `CreateIssueV4` | `project_id=<P>`, `name`, `tracker_id` (type), `description`, `parent_issue_id` (children), `priority_id`, optional `status_id` | VERIFIED |
| Show work item | `ShowIssueV4` | `project_id`, `issue_id` | VERIFIED |
| Update work item (description, status) | `UpdateIssueV4` | `project_id`, `issue_id`, `description`, `status_id` | VERIFIED |
| List / search work items | `ListIssuesV4` (or `SearchIssues`) | `project_id`, filters (tracker, name keyword), `limit`, `offset` | VERIFIED |
| List children | `ListChildIssuesV4` | `project_id`, `issue_id` | VERIFIED |

Examples:

```bash
# Phase 1: root item (Feature)
hcloud ProjectMan CreateIssueV4 --project_id=<P> --name="Light/dark theme switching" \
  --tracker_id=6 --cli-jsonInput=/tmp/reqflow-desc.json \
  --cli-profile=default --cli-region=cn-north-4 --cli-output=json
# /tmp/reqflow-desc.json : {"description": "<markdown/html description>"}

# Phase 2: child Task
hcloud ProjectMan CreateIssueV4 --project_id=<P> --name="Add theme toggle to header" \
  --tracker_id=2 --parent_issue_id=<STORY-ID> --cli-jsonInput=/tmp/reqflow-task.json ...

# Progress block / status update
hcloud ProjectMan ShowIssueV4 --project_id=<P> --issue_id=<REQ-ID> ...
hcloud ProjectMan UpdateIssueV4 --project_id=<P> --issue_id=<REQ-ID> --cli-jsonInput=/tmp/reqflow-upd.json ...
```

Updating the progress block = Show the item, append lines to the `req-flow progress` block in the description, Update with the full new description. Never drop the PM's text.

## CodeArts Repo — git + `CodeArtsRepo`

Branches, commits and pushes use plain git with the developer's existing credentials:

```bash
git fetch origin && git checkout -B reqflow/<REQ-ID>-<slug> origin/<default_branch>
git commit -m "feat(theme): add dark mode toggle (#<TASK-ID>)"
git push -u origin reqflow/<REQ-ID>-<slug>
```

| Action | Operation | Key parameters | Status |
|---|---|---|---|
| Create MR | `CreateMergeRequest` | `repository_id` (integer), `source_branch`, `target_branch`, `title`, `description`, optional `work_item_ids.[N]` | VERIFIED |
| Find MR | `ListMergeRequest` | `repository_id`, `state`, `search`; paging `page`/`per_page`. **No `source_branch` filter — search by branch name.** | VERIFIED |
| Show MR (state, conflicts) | `ShowMergeRequest` | `repository_id`, `merge_request_iid` | VERIFIED |
| Merge MR | `MergeMergeRequest` | `repository_id`, `merge_request_iid` (optional `force_merge`, `squash`) | VERIFIED |

Linking MR ↔ work items: `CreateMergeRequest` accepts `--work_item_ids.[N]=<ID>` — use it to link the root and Task IDs explicitly. Also keep `<REQ-ID>` in the MR title and `#<ID>` in commit messages and the MR description as a fallback.

## CodeArts Check — `CodeArtsCheck`

| Action | Operation | Key parameters | Status |
|---|---|---|---|
| List check tasks | `ShowTaskListByProjectId` | `project_id` | VERIFIED |
| Run check task on a branch | `RunTask` | `task_id=<check.task_id>`, `git_branch`, `git_url` (also `ref`, `username`, `access_token`) | VERIFIED |
| Poll progress | `ShowProgressDetail` | `task_id` (add `project_id` if required) | VERIFIED |
| Fetch findings | `ShowTaskDefects` (`ShowTaskDefectsStatistic` for counts) | `task_id`, paging | VERIFIED |

Polling: every 15 s, up to 20 min; report progress every ~2 min. Timeout → report as "check still running", do not treat as pass.

## CodeArts TestPlan — `CloudTest` (optional)

Used only when `testplan.enabled` is true. The Agent first checks `hcloud CloudTest --help` for an operation that runs a plan/suite and one that returns its results. If no such operation exists, tests are covered by the pipeline's test stage; say exactly that in the Phase 4 summary.

| Action | Operation | Status |
|---|---|---|
| Run test plan / suite | discover via `--help` | ASSUMED, may be unsupported |
| Get results | discover via `--help` | ASSUMED, may be unsupported |

## CodeArts Pipeline — `CodeArtsPipeline`

| Action | Operation | Key parameters | Status |
|---|---|---|---|
| Trigger run | `RunPipeline` | `project_id`, `pipeline_id`, run sources (branch = default_branch), `variables` (from `pipeline.params`); confirm params with `--help` | VERIFIED |
| Run status | `ShowPipelineRunDetail` | `project_id`, `pipeline_id`, `pipeline_run_id` | VERIFIED |
| Failed step log | discover via `--help` (step/job log operation) | `project_id`, `pipeline_id`, run/step IDs | ASSUMED |

Phase 5 only triggers the run and reports the run ID/URL. `status` queries the run; on failure, fetch the failed step's log, quote the relevant lines (trimmed), and explain the cause.

## Gaps and Fallbacks

| Gap | Fallback |
|---|---|
| Operation name differs in the installed KooCLI | Use the matching operation from `hcloud <Service> --help`; mention it to the user. |
| MR ↔ work item association | `CreateMergeRequest --work_item_ids.[N]=<ID>` links explicitly; also keep IDs in the MR title, description and commits. |
| TestPlan cannot be executed via CLI | Rely on the pipeline's test stage; state it in the Phase 4 summary. |
| Check task cannot target a branch via CLI | Not a gap: `RunTask --git_branch=<branch> --git_url=<repo>` targets the branch. Do not mark Phase 4 done without a real check result unless the user confirms a skip. |
| Description update rejected (size/format) | Keep the progress block short (one line per phase) and put details in the delivery summary. |
