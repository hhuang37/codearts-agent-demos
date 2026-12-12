---
name: req-flow
description: Human-in-the-loop requirement delivery workflow (req-flow) on Huawei Cloud CodeArts - one requirement, five roles, one workflow. PM writes the requirement (CodeArts Req) → SE splits it into Epic/Feature/Story/Task (CodeArts Req) → Dev writes code and opens an MR (CodeArts Repo) → Test runs CodeArts Check and CodeArts TestPlan and fixes findings → Ops merges the MR and triggers CodeArts Pipeline. All external actions go through Huawei Cloud KooCLI (`hcloud`) and git. Use this skill whenever the user invokes /req-flow, mentions "req-flow", or asks to create/clarify a requirement, split a requirement into tasks, develop a requirement, run code check / tests for a requirement, merge its MR, or release it through the pipeline — even if "req-flow" is never said. Supports a `mock` mode (local files only) for dry runs without a CodeArts environment.
---

# req-flow: One Requirement, Five Roles, One Workflow

## Positioning

Every role calls the same workflow (`/req-flow`) and completes its own step; the Agent drives the CodeArts tools and the humans steer ("AI runs the flow, humans set the direction"). The Agent never takes a decision that belongs to a human gate.

| # | Phase | Role | Trigger (example) | Agent does | CodeArts tool | Ends with |
|---|---|---|---|---|---|---|
| 1 | Write requirement | PM | `/req-flow <requirement text>` | Clarify, write requirement + acceptance criteria, create the root work item | CodeArts Req | **Human gate** |
| 2 | Split tasks | SE | `/req-flow split <REQ-ID>` | Analyse the repo, split into Feature/Story/Task with implementation notes | CodeArts Req | **Human gate** |
| 3 | Write code | Dev | `/req-flow develop <REQ-ID>` | Implement all Tasks on one branch, push, open one MR linked to the work items | CodeArts Repo | **Human gate** (MR review) |
| 4 | Pass checks | Test | `/req-flow test <REQ-ID>` | Run code check + tests on the MR branch, fix findings, re-run | CodeArts Check, CodeArts TestPlan | **Auto-confirm** when clean |
| 5 | Release | Ops | `/req-flow release <REQ-ID>` | Merge the MR (this command is the manual merge), trigger the pipeline, report the run | CodeArts Repo, CodeArts Pipeline | Done once the run is submitted |

`<REQ-ID>` is the CodeArts Req work item ID of the root requirement created in Phase 1. It is the sole credential of the flow.

Other commands: `/req-flow status <REQ-ID>` (report current phase, MR, latest check/pipeline result; explain pipeline failures from logs), `/req-flow list` (requirements managed by req-flow).

## Before Any Action

1. **Load the config.** Read `reqflow.config.json` at the repository root (format: `references/config.md`). If it is missing or a field needed by the current phase is empty, list the missing fields and stop — never guess IDs.
2. **Pick the mode.** `mode: "real"` → every external action runs through `hcloud` / `git` as specified in `references/codearts-cli.md`. `mode: "mock"` → follow `references/mock-backend.md` instead (local `.reqflow/` files, no network). Never mix modes inside one requirement.
3. **Restore state.** In real mode the state lives only in CodeArts: read the root work item and its `req-flow progress` block (see "Progress Record"), its children, and the MR found by branch name. Do not write local state files in real mode. Report "`<REQ-ID>` is at Phase N; done: ..." before continuing.
4. **Check the CLI once per session (real mode):** `hcloud version` and a cheap read call with the configured profile (e.g. show the root item, or list issues with limit 1). On auth/region errors, report the raw error and the config fields involved, then stop.

## Rules

1. **Gates belong to humans.** After Phases 1, 2 and 3, print the gate question and stop. Advance only on explicit confirmation (e.g. "confirmed"). Calling the next phase's command (`/req-flow split <ID>` after Phase 1, etc.) counts as confirmation of the previous gate.
2. **Phase 4 auto-confirms.** When code check and tests are clean, record the result and say "Phase 4 passed automatically. Ready for release: `/req-flow release <REQ-ID>`". It does not ask a question. If findings remain after the fix loop limit, stop and report them; a human decides.
3. **Merging is manual.** The Agent merges an MR only inside `/req-flow release <REQ-ID>`, i.e. when a human explicitly runs that command. Never merge as a side effect of any other phase.
4. **No skipping.** Phases run in order 1 → 5. If asked to skip (e.g. release without Phase 4), state the current phase and what is missing, and act only after the user confirms the skip explicitly; record the skip in the progress block.
5. **Role check.** Phase 1 = PM, 2 = SE, 3 = Dev, 4 = Test, 5 = Ops. If the caller's role clearly does not match, remind them but do not block.
6. **Never fabricate.** Every ID, URL and result reported to the user comes from a command's real output. If a command fails, show the error (trimmed) and the command that failed (secrets masked); do not pretend it succeeded.
7. **Secrets.** Credentials come from the KooCLI profile (`hcloud configure`). Never print, write or commit AK/SK or tokens; never put them in work items, commits or MR text.

## Phase 1 — Write Requirement (PM)

Input: `/req-flow <requirement text>`, e.g. `/req-flow Add light/dark theme switching to FastCRM`.

1. **Duplicate check:** search existing work items in the project whose title matches; if a req-flow item already exists, report its ID and ask whether to continue it or create a new one.
2. **Clarify (one round at most):** ask only questions that change delivery — scope (which pages/modules), target users, expected behaviour, acceptance criteria, constraints (compatibility, deadline). Skip questions the text already answers.
3. **Write the requirement:** title; description with sections `Background`, `Scope`, `Clarification Decisions` (question → decision, verbatim from the PM's answers), `Acceptance Criteria` (numbered, testable).
4. **Create the root work item** in CodeArts Req. Type: `Epic` for multi-feature requirements, otherwise `Feature` (config `req.root_type` may force one). Append the progress block with `Phase 1 done`.
5. **Gate:** `Phase 1 complete. Requirement created in CodeArts Req (ID: <REQ-ID>, <url>). Proceed to Phase 2 (task split by SE)?`

## Phase 2 — Split Tasks (SE)

Input: `/req-flow split <REQ-ID>`.

1. Read the root item (description and acceptance criteria). If not found, say so and list req-flow items (see Exceptions).
2. Read the repository enough to locate the affected modules, files, interfaces and data.
3. **Split by size, not by template:** Epic → Feature → Story → Task are the available levels; create only the levels the requirement needs. A small requirement may be a Feature with a few Tasks directly under Stories, or Stories with Tasks. Every leaf is a `Task`.
4. Each Task description must contain: goal; files/modules to change; approach (concrete enough that Phase 3 can implement it without a separate design doc); how it will be verified (which acceptance criterion it serves, which tests). There is no separate design document — the Task descriptions are the design.
5. Create the children with the parent links in CodeArts Req; then update the root item's progress block: `Phase 2 done`, with the list of child IDs.
6. **Gate:** print the tree (ID, type, title) and ask: `Phase 2 complete. <N> work items created under <REQ-ID>. Proceed to Phase 3 (development)?`

## Phase 3 — Write Code (Dev)

Input: `/req-flow develop <REQ-ID>`.

1. Read all Tasks under the root item (recursively). Implement **all** of them in one go on one branch: `reqflow/<REQ-ID>-<short-slug>` cut from `repo.default_branch` (pull first).
2. Follow each Task's notes. Keep changes minimal and in the project's existing style; add or update tests the Task asks for; run the project's fast local tests/linters if configured (`dev.local_check`).
3. Commit with messages that reference the work items, e.g. `feat(theme): add dark mode toggle (#<TASK-ID>)`; push the branch with git.
4. **Open one MR** from the branch to `repo.default_branch`. Title: `<REQ-ID> <requirement title>`. Description: requirement summary, list of Task IDs with one-line change notes, files changed, local check result. Link the work items (see `references/codearts-cli.md` → linking; if the API cannot link, the IDs in the title/description/commits are the link).
5. Update the progress block: `Phase 3 done`, branch, MR ID/URL.
6. **Gate:** `Phase 3 complete. MR !<MR-ID> opened for <REQ-ID> (<url>). Please review the MR. Proceed to Phase 4 (code check and tests)?`

## Phase 4 — Pass Checks (Test)

Input: `/req-flow test <REQ-ID>`.

1. Find the MR and branch from the progress block.
2. **Code check:** run the configured CodeArts Check task on the branch, wait for it to finish (poll per `references/codearts-cli.md`), fetch the findings. Blocking = severity at or above `check.block_severity` (default: major).
3. **Tests:** run the configured CodeArts TestPlan plan/suite if one is configured and the CLI supports running it; otherwise the pipeline's test stage covers tests — say so in the report rather than claiming tests ran.
4. **Fix loop:** for blocking findings or failed tests, fix the code (and add missing tests), commit `fix: ... (#<REQ-ID>)`, push to the same branch, re-run. At most `check.max_fix_rounds` rounds (default 3).
5. **Auto-confirm:** when nothing blocking remains, update the progress block `Phase 4 done (auto)` with the check summary (counts by severity, fixed items, test result) and print: `Phase 4 passed automatically: <summary>. Ready for release: /req-flow release <REQ-ID>`.
6. If the limit is reached with blocking items left: progress block `Phase 4 blocked`, list remaining findings with file:line, stop.

## Phase 5 — Release (Ops)

Input: `/req-flow release <REQ-ID>` — this explicit command is the manual merge decision.

1. Verify Phase 4 is `done` (or a recorded, confirmed skip). Check the MR is still open and mergeable; if it has conflicts, report and stop.
2. **Merge the MR** into `repo.default_branch`.
3. **Trigger the pipeline** `pipeline.id` on `repo.default_branch` (with `pipeline.params` if configured). Submitting the run is the end of the Agent's job: the pipeline runs its own build, tests and deployment. Do not poll to completion unless the user asks.
4. Update the work items: root and Tasks to the configured done status (`req.status_done_id`); progress block `Phase 5 done`, MR merged, pipeline run ID/URL.
5. Write the delivery summary (template below) into the progress block of the root item and print it.
6. Later `/req-flow status <REQ-ID>` shows the pipeline run status; on failure, fetch the failed step's log and explain the cause and the likely fix.

## Progress Record (real mode)

The root work item's description ends with a block owned by req-flow; append to it, never rewrite the PM's text above it:

```
---
req-flow progress
- Phase 1 done | 2026-12-02T10:00 | PM | root item created
- Phase 2 done | ... | SE | children: 1234, 1235, 1236
- Phase 3 done | ... | Dev | branch reqflow/1233-theme, MR !42
- Phase 4 done (auto) | ... | Test | check: 0 blocking (2 minor), fixed 3
- Phase 5 done | ... | Ops | MR !42 merged, pipeline run <id>
```

The current phase = the highest `done` line. If the block is missing or damaged, rebuild it from facts in CodeArts (children exist → 2; MR on `reqflow/<REQ-ID>-*` → 3; MR merged → 5) and tell the user what was inferred.

## Delivery Summary Template

```markdown
# <requirement title> Delivery Summary
## Requirement (<REQ-ID>)
## Key Clarification Decisions
## Work Items (tree)
## Changes (files/modules, MR !<id>)
## Verification (code check + tests)
## Release (merge commit, pipeline run)
## Open Items
```

## Exceptions

- **Work item not found:** say so, list req-flow requirements in the project (title contains or progress block exists), ask which one; never invent content.
- **Command fails:** show the trimmed error, the failing step, and what was already done; leave the progress block consistent (only log steps that really succeeded). Retry only idempotent reads automatically (once).
- **Advancement without gate confirmation:** state the current phase and the pending gate question.
- **CLI capability gap:** if `references/codearts-cli.md` marks an action as unsupported, use the documented fallback and say which fallback was used.
