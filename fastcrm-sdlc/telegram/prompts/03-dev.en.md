# 03 Dev 提示词（英文）· req-flow Phase 3

- 用法、占位符、事先准备和应停的位置与 [`03-dev.zh.md`](03-dev.zh.md) 相同；只是提示词用英文，用于英文那一轮对比
- 只跑一次：一个分支，每个 Task 至少一次提交，最后开 1 个 MR

```text
/req-flow develop <EPIC_ID>
I am the developer (Dev) for FastCRM. This is req-flow Phase 3 (write code).

[Role]
- Read every Task under the Epic and the full acceptance criteria of each Task's parent Story, then implement the scope each Task defines.
- Only touch the files listed in the Tasks. Do not reorder or refactor code unrelated to the Tasks, and do not add switches or demo-data scripts.
- Phase 3 only: do not run code checks, merge the MR, or trigger the pipeline.

[This requirement]
- Implement the 3 Tasks in the order T1 -> T2 -> T3 (T2 and T3 depend on T1's web/notify.py).
- Use a single branch, reqflow/<EPIC_ID>-telegram-notify, cut from the latest main.
- At least one commit per Task, with that Task's ID in the message, for example "feat(notify): add Telegram sender (#<TASK_ID>)".
- Tests must mock httpx.post and never call api.telegram.org; a mock without a configured return value must fail the test. Replace the background send with a synchronous call in tests. Prove with a test that unauthenticated requests get 401.
- Demo database: FASTCRM_DB=<DEMO_DB>; the app runs at http://localhost:5006; the login account is in the comment at the top of web_app.py.

[Steps]
1. Give me an implementation plan of up to 10 lines and wait for my confirmation.
2. Create the branch, implement in order, and commit.
3. Run python -m pytest -q and report the pass count.
4. Verify locally:
   a. Start the app with empty TELEGRAM_BOT_TOKEN and TELEGRAM_CHAT_ID and do each action once: click Send to Telegram on /tasks, create a task on a deal page, and change a task's status on a deal page. Confirm the button shows "⚠️ Telegram not configured", creating and status changes still work, the page does not error, and nothing is sent.
   b. Restart the app without the empty overrides (I have configured .env), do the same three actions once each, then stop and wait for me to confirm that the three messages in the Telegram group have the right format.
5. After I confirm, push the branch and open one MR targeting main:
   - Title: <EPIC_ID> Telegram task notifications
   - Description: requirement summary, the 3 Task IDs with a one-line change note each, changed files, pytest result, local verification result
   - Linked work items: the Epic and the 3 Tasks
   Then append Phase 3 done (branch, MR ID) to the Epic's req-flow progress block and stop at the req-flow Phase 3 gate. Leave review and merge to a human.

[Common constraints]
- Work only in the CodeArts project <PROJECT_NAME> (project_id <PROJECT_ID>) and the repository <REPO_SSH>. Every ID, link and result you report must come from real command output; never make one up.
- Stop and wait for my confirmation before any write to CodeArts (creating or changing work items, pushing, opening an MR). Never merge an MR.
- Do not read, print, or commit values from .env. The bot token and chat ID must never appear in work items, code, tests, commit messages, or MRs.
- No new third-party dependencies (use the existing httpx and the standard library's threading). No database schema changes.
- Use the quoted English strings from the Stories verbatim for UI text and Telegram messages. No Chinese in code.
- The project already has a global auth gate, _gate, that returns 401 for unauthenticated POSTs. Do not add a second login check.
- Work item type mapping: Epic=5, Feature=6, Story=7, Task=2.
- If something needs my decision, ask me instead of guessing.
```
