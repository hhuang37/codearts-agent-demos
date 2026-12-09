# CodeArts Agent Demos

[English](README.md) | 简体中文

Hands-on demos of CodeArts Agent features — step-by-step guides and screen recordings.

CodeArts Agent 各特性的实操 demo 合集：分步图文指南 + 录屏。

## Demos

| 特性 | 说明 | 对照结果 | 指南 | 视频 | 状态 |
| --- | --- | --- | --- | --- | --- |
| Codebase | 代码索引（Cloud Index）开关对源码定位问答的影响 | 关闭 10 min 46 s → 开启 1 min 41 s（约 6.4x） | [中文](codebase/codebase_readme.zh-CN.md) | [7 分 13 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.1.0/codebases_demo.mp4) | 已完成 |
| Agent Team | 多智能体协作：Leader 拆解分派，Teammate 并行执行同一条需求 | 一条需求并行产出电商首页与商品、架构文档 | [中文](agentteam/agentteam_readme.zh-CN.md) | [4 分 17 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.3.0/agentteams-demo.mp4) | 已完成 |
| SDD | 规范驱动开发：一句业务需求经 `/sdd-new` → `/sdd-design` → `/sdd-tasks` → `/sdd-apply` 变成 spec、设计、任务和可验证的页面 | 单个静态页面上完成两轮增量需求（工单登记 + 唯一工单编号） | [中文](sdd/sdd_readme.zh-CN.md) | [11 分 09 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.2.0/sdd_demo.mp4) | 已完成 |
| 自定义智能体 | 主/子智能体协作：主智能体规划并依次调度联网研究、事实核查、报告撰写三个子智能体 | 一道事实题跑通四角色流水线，产出含 Summary/Findings/Insights/Citations 与来源链接的短报告 | [中文](customagent/docs/deep-research-custom-agent-demo.zh-CN.md) | [2 分 37 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.4.0/customagent-demo.mp4) | 已完成 |
| AI 前端开发 | AI 辅助前端开发：浏览器里直接预览页面效果，按所见迭代修改代码 | 框选页面标题加一句自然语言提示即完成改色，重新预览验证生效 | [中文](frontend-dev/frontend-dev.zh-CN.md) | [1 分 10 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.7.0/frontend-demo.mp4) | 已完成 |
| CLI Serve | `codearts serve` / `codearts attach` 远程会话接力：主机1跑日志分析任务并把会话暴露在本机端口，主机2在另一终端接续同一会话 | 后续终端沿用原会话上下文，完成后续追问并产出整理结果 | [中文](serveattach/cli_serve_attach.zh-CN.md) | [3 分 52 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.5.0/cli_serve_demo.mp4) | 已完成 |
| 技能市场 | 从官方技能市场安装 Skill（skill-reviewer），再调用它审查另一个 Skill，验证安装与调用流程 | 15 项检查：9 通过、5 警告、1 未通过，综合 85/100（pass_with_warnings） | [中文](huaweiskill/huaweiskill.zh-CN.md) | [2 分 33 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.6.0/huaweiskill_demo.mp4) | 已完成 |
| Agentic SDLC | FastCRM 端到端交付：本地运行、导入 CodeArts Repo、构建并推送 SWR、部署 CCE 并配置 ELB/NAT，再用 CodeArts Req、Agent 和 Pipeline 交付主题切换 | CCE 上验证深浅色主题；手动运行 4 分 8 秒、Push 触发运行 3 分 49 秒均通过；14 项测试通过 | [中文](fastcrm-sdlc/README.zh-CN.md) | [2 分 42 秒](https://github.com/hhuang37/codearts-agent-demos/releases/download/v0.8.0/fastcrm-sdlc-demo.mp4) | 已完成 |
| 小语种语言切换 | 通过 Response Language 设为 Auto 加语言规则，让智能体切换到小语种回复；附回复语言不稳定时的项目级插件保底方案 | 无论用哪种语言提问，智能体始终以印尼语稳定回复 | [中文](minor_language_test/minor_language_test.zh-CN.md) | — | 已完成 |

## 说明

本仓内容为个人实践记录，非华为云官方文档；转载请注明出处。

本仓文档遵守 [CONSTITUTION.md](CONSTITUTION.md)：源文档中的每一张截图在各语言版本中一律保留，推送前用 [`scripts/check-doc-images.ps1`](scripts/check-doc-images.ps1) 校验。
