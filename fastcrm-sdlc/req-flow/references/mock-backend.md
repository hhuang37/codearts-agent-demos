# req-flow Mock Mode

Used when `reqflow.config.json` has `"mode": "mock"` (or no config exists and the user asks for a dry run). Every CodeArts action is replaced by a local file operation; the phases, gates, auto-confirm in Phase 4 and the manual merge in Phase 5 behave exactly as in real mode. Mock mode is for testing the flow without a CodeArts environment — it is not used in real mode, and real mode never reads or writes `.reqflow/`.

## Storage Layout

```
.reqflow/
├── state.json
├── items/
│   └── REQ-001/
│       ├── item.md            # root requirement (description + progress block)
│       ├── tree.md            # Phase 2 split: Feature/Story/Task with notes
│       ├── check.md           # Phase 4 check + test results, fix rounds
│       └── report.md          # Phase 5 delivery summary
├── mrs/
│   └── MR-001.json
└── pipeline/
    └── RUN-001.json
```

Read `state.json` before any action; write it back right after each artifact is written.

## IDs

- Root requirement: `REQ-NNN`; child items: `REQ-NNN.k` (e.g. `REQ-001.3`), numbered in creation order.
- MR: `MR-NNN`; pipeline run: `RUN-NNN`; all global auto-increment from 001.

## state.json

```json
{
  "items": [
    {
      "id": "REQ-001",
      "title": "Light/dark theme switching",
      "type": "feature",
      "phase": 3,
      "phase_status": "awaiting-approval",
      "children": ["REQ-001.1", "REQ-001.2"],
      "branch": "reqflow/REQ-001-theme",
      "mr": "MR-001",
      "pipeline_run": null,
      "status": "Open",
      "updated_at": "2026-12-02T10:30:00"
    }
  ],
  "mrs": [
    { "id": "MR-001", "item": "REQ-001", "title": "REQ-001 Light/dark theme switching",
      "source": "reqflow/REQ-001-theme", "target": "master",
      "status": "open", "created_at": "...", "merged_at": null }
  ],
  "runs": [
    { "id": "RUN-001", "item": "REQ-001", "branch": "master", "status": "submitted", "created_at": "..." }
  ]
}
```

- `phase`: highest completed phase (0 = just created). `phase_status`: `in-progress` | `awaiting-approval` (Phases 1–3) | `done`.
- Phase 4 goes straight from `in-progress` to phase 4 `done` (auto-confirm) or `blocked`.
- `status` of the root item: `Open` → `In-Progress` (from Phase 3) → `Done` (Phase 5).

## Action Mapping

| Real action | Mock action |
|---|---|
| Create root work item | Write `items/REQ-NNN/item.md`, register in state.json |
| Create child work items | Write `tree.md` (ID, type, title, parent, task notes), set `children` |
| Create branch / commit / push | Real git branch and commits in the local repo are allowed; **no push**. Record the branch name. If the user prefers no code changes, write the planned change list into `tree.md` instead. |
| Create MR | Write `mrs/MR-NNN.json`, set `mr` |
| Run Check / TestPlan | Review the diff against the Task notes and conventions; write findings and fix rounds to `check.md` |
| Merge MR (`/req-flow release`) | Set MR `status: merged`, `merged_at`; merge the branch locally only if the user agrees |
| Trigger pipeline | Write `pipeline/RUN-NNN.json` with `status: submitted` |
| Update work item status | Update `status` in state.json and the progress block in `item.md` |

## Phrasing

Use the real-flow phrasing, then add one line: `(mock: written to .reqflow/..., no CodeArts backend connected)`.
