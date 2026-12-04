---
name: fastcrm-req-flow-demo
description: 用三个 CodeArts Agent IDE 会话演示 FastCRM 的需求创建、Story 拆解和任务开发。
disable-model-invocation: true
---

# FastCRM 三角色交接演示

按用户指定的角色执行当前一步。复用 IDE 已有的 CodeArts Req、Repo 和本地开发工具。每个会话使用指定的项目和工作项编号读取上下文。仅做演练时，输出该角色的草稿和交接核对点。

1. **产品经理｜接一句业务需求。** 澄清影响范围和可观察的验收标准，给出 Epic → Feature → Story 草稿。确认后在 Scrum 项目中依父子顺序创建或复用工作项，返回实际 Story 编号和链接。
2. **SE｜接 Story 编号。** 从 Req 读取 Story，再查看代码。把改动范围、实现步骤和完成条件写成 Task 草稿。确认后在 Story 下创建或复用子 Task，核对父项并返回实际 Task 编号和链接。
3. **开发人员｜接 Task 或 Story 编号。** 用 Task 确定改动范围，用父 Story 确定验收标准。若入口是 Story，直接读取其验收标准。按仓库约定在分支开发并本地验证，提交关联本次工作项的 MR，返回验证结果与 MR 链接，交给人工评审。

## 示例输入

- 产品经理「我希望 FastCRM 能切换深浅色，刷新和重新登录后记得我的选择。」
- SE「读取 Story #3753223，给我一条可交给开发的技术 Task。」
- 开发人员「按 SE 刚交付的 Task 编号开发，并读取它的父 Story。」演示时把实际编号填入该会话。
