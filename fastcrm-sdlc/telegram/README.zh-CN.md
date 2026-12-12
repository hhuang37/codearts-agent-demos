# FastCRM 的 Telegram 任务通知｜`/req-flow` 从需求到上线

本次演示围绕 CodeArts Req 的 Epic **`3755098`** 展开，记录 PM 定义需求、SE 拆解任务、Dev 开发、QA 本地验收，以及人工合入 MR、流水线发布和 CCE 上线后的验证。

本次演练五个角色调用的 Skill 物料见 [`/req-flow` Skill](../req-flow/SKILL.md)，`references/` 下是 CodeArts CLI 参考、配置说明和 mock 后端说明。FastCRM 从零构建到基线上线的过程见 [使用 CodeArts 从零完成 FastCRM 的构建与交付](../README.zh-CN.md)。

FastCRM 将任务通知以英文纯文本发送到一个固定的 Telegram 群。验证覆盖三个场景。

| 场景 | FastCRM 操作 | Telegram 消息 |
| --- | --- | --- |
| 手动提醒 | 在 Tasks 列表中点击 `Send to Telegram` | `#reminder` |
| 状态变更 | 在商机详情页更新任务状态 | `#status_update` |
| 新建任务 | 在商机详情页创建任务，可填写截止日期 | `#new_task` |

## 1. Phase 1｜PM 定义需求并创建工作项

在 IDE 中以 PM 角色调用 `/req-flow`。最初的输入提出任务状态变更通知，完整提示词还定义了手动提醒、新建任务通知和各自的验收标准。工作区中的提示词见 [01-pm.en.md](./prompts/01-pm.en.md)。

```text
/req-flow
I am the product manager (PM) for FastCRM. This is req-flow Phase 1 (write requirement).
I want to send a Telegram notification whenever a task's status changes.
See ./prompts/01-pm.en.md for the full requirement.
```

![IDE 中提交 Phase 1 的 PM 提示词](./images/fig01-pm-prompt.png)

*图 1. PM 提交 `/req-flow` 指令并引用英文提示词，Agent 开始分析。*

![Agent 查重后列出一个 Epic、一个 Feature 和三个 Story](./images/fig02-pm-work-items.png)

*图 2. Agent 报告项目内未找到重复项，列出拟建的 5 个工作项，等待确认后写入 CodeArts。*

![确认写入后，CodeArts Req API 返回错误 PM.02101004](./images/fig03-req-api-error.png)

*图 3. 用户确认后，Agent 报告 S1 `3755100` 已创建。后续写入遇到 `PM.02101004`，Agent 针对验收文案中的 emoji 提出处理方案。*

![Phase 1 完成，Agent 回读并报告五个工作项及父子关系](./images/fig04-pm-phase1-done.png)

*图 4. 用户选择在 S2、S3 的工作项描述中使用占位符，并在应用实现中保留原定 emoji。Agent 报告 5 个工作项已创建并回读核对。*

本阶段产出 Epic `3755098`（FastCRM messaging channel integration）和其下的 Feature `3755099`（Telegram task notifications）。Feature 下的三个 Story 分别是手动提醒 `3755100`、状态变更通知 `3755101` 和新建任务通知 `3755102`。

## 2. 在 CodeArts Req 中核对需求

打开 **CodeArts Req → Work Items**，展开 Epic 和 Feature，查看工作项的父子层级与状态。

![CodeArts Req 中展开的 Epic、Feature 和首条 Story](./images/fig05-req-epic-feature.png)

*图 5. 画面可见 Epic `3755098`、Feature `3755099` 及其下的手动提醒 Story `3755100`，状态均为 `New`。拆解后的完整需求树见图 9。*

## 3. Phase 2｜SE 拆解技术任务

以 SE 角色运行 `/req-flow split 3755098`，并引用 [02-se.en.md](./prompts/02-se.en.md)。Agent 先查看现有会话校验、任务状态更新、新建任务的路由和任务列表，再为每个 Story 拟定一个 Task。

```text
/req-flow split 3755098
I am the SE for FastCRM. This is req-flow Phase 2 (split tasks).
See ./prompts/02-se.en.md for the task breakdown instructions.
```

![SE 提交拆分指令，Agent 开始检查现有代码](./images/fig06-se-code-review.png)

*图 6. Agent 开始调研已有代码，为拆分三个 Story 做准备。*

![Agent 给出三个 Task 的实现与测试方案](./images/fig07-se-task-draft.png)

*图 7. 拆分草案说明手动按钮的就地反馈、状态变更的后台发送，以及新建任务时的截止日期和负责人。后两项复用第一项的 `web/notify.py`。*

![Agent 报告三个 Task 已创建并回读](./images/fig08-se-tasks-created.png)

*图 8. Agent 回读 3 个 Task 的父子关系，将 `Phase 2 done` 和 Task ID 记入 Epic。*

![CodeArts Req 展开 Epic、Feature、三个 Story 和各自的 Task](./images/fig09-req-full-tree.png)

*图 9. CodeArts Req 显示 1 个 Epic、1 个 Feature、3 个 Story 和 3 个 Task，共 8 个工作项，截图中均为 `New`。*

| Story | Task | 实现范围 |
| --- | --- | --- |
| S1 `3755100` | T1 `3755105` | 实现 Telegram 发送模块、Tasks 列表按钮和手动发送路由 |
| S2 `3755101` | T2 `3755106` | 在有效的任务状态变更后后台发送通知 |
| S3 `3755102` | T3 `3755107` | 在新建任务后后台发送通知，包含截止日期和负责人 |

## 4. Phase 3｜Dev 实现功能并验证本地发送

以 Dev 角色调用 `/req-flow develop 3755098`。按 T1 → T2 → T3 实现，开发分支为 `reqflow/3755098-telegram-notify`。实现范围、本地验证和 MR 要求见 [03-dev.en.md](./prompts/03-dev.en.md)。

```text
/req-flow develop 3755098
I am the developer (Dev) for FastCRM. This is req-flow Phase 3 (write code).
Implement the three Tasks and verify their parent Stories' acceptance criteria.
See ./prompts/03-dev.en.md for the development instructions.
```

### 4.1 开发与空配置验证

![IDE 中启动需求 3755098 的开发阶段](./images/fig10-dev-start.png)

*图 10. Dev 提交开发指令，指定 Epic `3755098` 和 Phase 3 的英文提示词。*

![Agent 报告 37 项测试通过以及空配置下的按钮反馈](./images/fig11-dev-tests-not-configured.png)

*图 11. 用户确认开始开发后，Agent 报告 37 项自动化测试通过。空配置下，`/tasks` 返回 `200`，页面显示 `Notify` 列，点击按钮返回 `Telegram not configured`。一次验证操作未获授权，流程在此暂停。*

![本地创建和更新任务成功，Telegram 发送提示未配置](./images/fig12-dev-local-blocked.png)

*图 12. 恢复验证后，`Telegram verification task` 创建成功，也能改为 `In Progress`。手动发送仍提示 `Telegram not configured`，Agent 随后要求补齐仓库根目录的 `.env`。*

### 4.2 配置 Telegram 群

将机器人加到目标 Telegram 群。通过 Bot API 的 `getUpdates` 找到群组记录里的 `chat.id`，然后在本地 `.env` 中填写 `TELEGRAM_BOT_TOKEN` 和 `TELEGRAM_CHAT_ID`。重启本地应用后再验证真实发送。

![说明页列出通过 Telegram Bot API 获取群 Chat ID 的步骤](./images/fig13-telegram-chat-id-guide.png)

*图 13. 配置说明给出入群、发送 `/start@机器人用户名` 或提及机器人、查找群组 `chat.id` 的步骤。*

![Telegram 的 fast crm 群已经加入机器人](./images/fig14-telegram-group-bot.png)

*图 14. `fast crm` 群成员列表中已出现机器人，聊天中可以看到发给机器人的启动消息。*

![getUpdates 响应中的群组 chat.id](./images/fig15-telegram-getupdates.png)

*图 15. `getUpdates` 返回 `ok: true`。标出的 `my_chat_member.chat.id` 来自 `type: group` 的记录，该记录显示机器人成员状态从 `left` 变为 `member`。*

![IDE 中的 .env 已填写两项 Telegram 环境变量](./images/fig16-env-telegram-vars.png)

*图 16. IDE 中的 `.env` 已填入两项 Telegram 配置，截图中配置值已打码。*

### 4.3 核对实际收件并确认创建 MR

![启用配置后执行本地操作，手动发送显示 Sent](./images/fig17-local-send-sent.png)

*图 17. 配置保存后，Agent 报告创建任务、修改状态均返回 `200`，手动发送显示 `Sent`。用户在此确认可以推送分支并创建 MR。*

![Telegram 群收到本地新建任务通知和手动提醒](./images/fig18-telegram-new-task-reminder.png)

*图 18. Telegram 群里直接可见 `Telegram live check` 的 `#new_task` 和 `Telegram verification task` 的 `#reminder`。状态变更的本地记录见图 17，群内 `#status_update` 的收件截图见图 29。*

## 5. Phase 4｜QA 本地验收并复核 MR

以 QA 角色运行 `/req-flow test 3755098`，按 Story 验收标准在本地测试。有问题就在开发分支修复并重跑，通过后提交修复并更新 MR。本阶段指令明确要求在本地测试。CodeArts 流水线的 `Check` 阶段见第 6 节。

```text
/req-flow test 3755098

Test requirement 3755098. I am acting as a QA engineer. Please perform local testing based on the requirement and its acceptance criteria. Do not use the Check feature in CodeArts for testing.

If any issues are identified, fix the code directly and rerun the local tests until all acceptance criteria are satisfied. Once all tests pass, commit the changes and resubmit the MR.

Provide a summary of the test results, identified issues, code fixes, and MR status.
```

![QA 汇总显示 37 项测试通过，MR !2 处于 opened](./images/fig19-qa-summary-mr-open.png)

*图 19. 本地 QA 报告 37 项通过、0 项失败，其中 15 项覆盖本次需求，22 项为既有测试。此时 MR `!2` 处于 `opened`，目标分支为 `main`。*

## 6. 人工合入 MR 并查看流水线

在 CodeArts Repo 中人工审核并合入 MR `!2`。本次记录了同一个 `main` 提交 `ae8b7d71` 的两次流水线运行。

![CodeArts Repo 中待合入 main 的 MR !2 和 Merge 按钮](./images/fig20-repo-merge-mr.png)

*图 20. 合入前的 MR 页面显示 4 个提交、6 个变更文件，红框标出人工操作入口 `Merge`。*

![合入后由 Push 触发的流水线第 3 次运行仍在进行](./images/fig21-pipeline-push-running.png)

*图 21. `main` 的合并提交触发 `fastcrm-pipline` 第 `#3` 次运行，触发方式为 `Push`，截图时状态为 `Running`。*

![同一提交的流水线第 4 次手动运行成功](./images/fig22-pipeline-manual-success.png)

*图 22. 同一提交的第 `#4` 次运行由 `Manual` 触发，耗时 3 分 59 秒，`Check`、`Build` 和 `Kubernetes发布` 三个阶段全部完成。*

## 7. 在 CCE 配置环境变量并重启工作负载

打开 FastCRM 工作负载的 **Upgrade Workload** 页面，在容器环境变量中填写 `TELEGRAM_BOT_TOKEN` 和 `TELEGRAM_CHAT_ID`，应用配置并让应用随工作负载重新启动。

![CCE 的 Upgrade Workload 表单中填写两项 Telegram 环境变量](./images/fig23-cce-env-upgrade.png)

*图 23. CCE 表单显示两项环境变量的配置位置。应用重启后的功能结果见第 9 节。*

## 8. Phase 5｜核对 `/req-flow` 的发布记录

第 1 至 7 节记录 Epic `3755098` 和 MR `!2` 的交付过程。本节使用 /req-flow 的 release检查目前的需求开发状态

人工合入 MR、运行流水线并完成 CCE 重新部署后，以 Ops 角色在 IDE 中运行 `/req-flow release xxx`，并告知 Agent 流水线和部署已完成。Agent 将合并提交、流水线运行和 CCE 重新部署记入 Epic 的 `/req-flow` 进度记录。

```text
/req-flow release xxx
I have already run the pipeline and redeployed FastCRM to CCE.
```

![IDE 中 Agent 汇总 Epic 3755150 的发布核对结果](./images/fig24-release-summary.png)

*图 24. Agent 确认 MR `!3` 已合入 `main`，合并提交为 `fb7852f`。本地同步该提交后，40 项测试全部通过。Epic 的进度记录显示 5 个阶段均已完成，此时 8 个工作项仍为 `New`。*

用户回复 `closing them`，确认按 Task → Story → Feature → Epic 的顺序批量关单。Agent 为各工作项补上关单备注，并逐项回读状态。

![Agent 回读确认 Epic 3755150 需求树中的 8 个工作项均已关闭](./images/fig25a-req-all-closed.png)

*图 25a. Agent 回读确认 8 个工作项均为 `Closed`。其中 4 次调用起初因 API 成功响应中的空错误字段被误标为 `FAIL`。*

打开 **CodeArts Req → Work Items**，展开 Epic `3755150` 下的工作项，核对 `Status` 和 `Closed On` 两列。

![CodeArts Req 工作项列表显示 Epic 3755150 及其下属工作项均为 Closed](./images/fig25b-req-closed-list.png)

*图 25b. 页面显示 1 个 Epic、1 个 Feature、3 个 Story 和 3 个 Task，8 项状态均为 `Closed`，且都有关闭时间。*

## 9. 在 CCE 部署的 FastCRM 上验收三个通知场景

每个场景按「FastCRM 操作 → Telegram 群收件」成对核对。本次使用 `Granite Systems` 商机下的任务进行验证。

### 9.1 在任务列表手动发送提醒

在 **Tasks** 页找到 `Prepare proposal`，点击 `Notify` 列的 **Send to Telegram**。

![Tasks 页面 Prepare proposal 行的 Send to Telegram 按钮](./images/fig26-tasks-send-button.png)

*图 26. 红框标出 `Prepare proposal` 的手动发送入口，任务当时为 `In Progress`。*

![Telegram 收到 Prepare proposal 的 reminder 消息](./images/fig27-telegram-reminder.png)

*图 27. 群内在 21:11 收到 `[FastCRM] #reminder`，显示任务、商机、优先级、当前状态、截止日期和负责人。*

### 9.2 变更任务状态并验证自动通知

在 `Granite Systems` 商机详情的 **Tasks** 区，把高优先级的 `Prepare proposal` 从 `In Progress` 改为 `Done`。

![商机详情页将高优先级的 Prepare proposal 状态改为 Done](./images/fig28-deal-status-done.png)

*图 28. 红框标出状态下拉菜单中的 `Done`。*

![Telegram 收到 Prepare proposal 从 In Progress 变为 Done 的消息](./images/fig29-telegram-status-update.png)

*图 29. 群内在 21:12 收到 `[FastCRM] #status_update`，消息明确显示 `In Progress → Done`，并列出关联商机和负责人。*

### 9.3 新建任务并验证自动通知

在同一商机详情页的 **Tasks** 区填写 `start a new conversation`，选择 `Low` 优先级和截止日期 `2026-07-11`，点击 **Add**。

![商机详情页填写 start a new conversation 后点击 Add](./images/fig30-deal-new-task-form.png)

*图 30. 红框标出新建任务的 `Add` 按钮。表单可见任务名、优先级和截止日期。*

![Telegram 收到包含截止日期和负责人的 new_task 消息](./images/fig31-telegram-new-task.png)

*图 31. 群内在 21:13 收到 `[FastCRM] #new_task`，包含任务名、`Low`、`2026-07-11`、关联商机和负责人。同屏也保留了前两个场景的收件记录。*
