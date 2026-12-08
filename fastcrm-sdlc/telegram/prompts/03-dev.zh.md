# 03 Dev 提示词（中文）· req-flow Phase 3

- **谁用**：开发，在 SE 阶段完成后、于 CodeArts 的 GLM 5.3 中执行。**只跑一次**，3 个 Task 在同一个分支上完成，最后开 1 个 MR
- **产出**：分支 `reqflow/<EPIC_ID>-telegram-notify`，每个 Task 至少一次提交，1 个指向 `main` 的 MR
- **事先准备**：`.env` 已填好 Telegram 变量，演示库已用 `seed.py` 灌好（见指南 §3）
- **填写占位符**：`<EPIC_ID>`、`<PROJECT_NAME>`、`<PROJECT_ID>`、`<REPO_SSH>`、`<DEMO_DB>`（演示库路径）
- **GLM 应该停三次**：① 给出实现计划后；② 真实发送后，等你确认群消息；③ 开好 MR 后（Phase 3 门禁）
- **之后**：Test（`/req-flow test <EPIC_ID>`）和 Release（`/req-flow release <EPIC_ID>`）由你自己写提示词

```text
/req-flow develop <EPIC_ID>
我是 FastCRM 的开发（Dev），本次执行 req-flow Phase 3（写代码）。请用中文回复。

【角色】
- 读取 Epic 下的全部 Task，以及每个 Task 父 Story 的完整验收标准，按 Task 划定的范围实现。
- 只改 Task 中列出的文件。不重排、不重构与 Task 无关的代码，不加开关，不加演示数据脚本。
- 只做 Phase 3：不运行代码检查，不合并 MR，不触发流水线。

【本次需求】
- 3 个 Task 按 T1 → T2 → T3 的顺序实现（T2、T3 依赖 T1 的 web/notify.py）。
- 只用一个分支 reqflow/<EPIC_ID>-telegram-notify，从最新的 main 切出。
- 每个 Task 至少一次提交，提交信息带该 Task 的编号，例如 "feat(notify): add Telegram sender (#<TASK_ID>)"。
- 测试必须 mock httpx.post，不访问 api.telegram.org；mock 没有设置返回值时，测试应该直接失败。后台发送在测试中替换为同步执行。用测试证明未登录的请求返回 401。
- 演示库：FASTCRM_DB=<DEMO_DB>，应用地址 http://localhost:5006，登录账号见 web_app.py 顶部注释。

【执行步骤】
1. 先给出不超过 10 行的实现计划，等我确认。
2. 切分支，按顺序实现并提交。
3. 运行 python -m pytest -q，报告通过数量。
4. 本地验证：
   a. 用空的 TELEGRAM_BOT_TOKEN 和 TELEGRAM_CHAT_ID 启动应用，各操作一次：在 /tasks 点 Send to Telegram、在商机页新建任务、在商机页改任务状态。确认按钮显示 "⚠️ Telegram not configured"，新建和改状态照常生效，页面不报错，也不发送消息。
   b. 不设空值，重新启动应用（.env 已由我配置好），再把上面三个操作各做一次，然后停下来，等我确认 Telegram 群里收到的三种消息格式正确。
5. 我确认后，推送分支，创建 1 个目标为 main 的 MR：
   - 标题：<EPIC_ID> Telegram 任务通知
   - 描述：需求摘要、3 个 Task 的编号和一行改动说明、改动文件、pytest 结果、本地验证结论
   - 关联工作项：Epic 和 3 个 Task
   然后在 Epic 的 req-flow progress 记录中追加 Phase 3 done（分支、MR 编号），按 req-flow 的 Phase 3 门禁停下。MR 留给人工评审和合并。

【通用约束】
- 只在 CodeArts 项目 <PROJECT_NAME>（project_id <PROJECT_ID>）和代码仓 <REPO_SSH> 中工作。所有编号、链接和结果都必须来自命令的真实输出，不要编造。
- 任何写入 CodeArts 的操作（建或改工作项、推送、开 MR）之前，先停下来等我确认。不要合并 MR。
- 不要读取、输出或提交 .env 中的值。Bot Token 和 Chat ID 不得出现在工作项、代码、测试、提交信息或 MR 中。
- 不新增第三方依赖（只用已有的 httpx 和标准库 threading），不改数据库表结构。
- 界面文字和 Telegram 消息逐字使用 Story 中引号里的英文字符串，代码里不要出现中文。
- 项目已有全局登录拦截 _gate，未登录的 POST 会被返回 401，不要再写一套登录校验。
- 工作项类型映射：Epic=5、Feature=6、Story=7、Task=2。
- 需要我决定的事先问我，不要猜。
```
