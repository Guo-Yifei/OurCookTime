# Contributing

这份仓库已经进入 GitHub 协作阶段。为了让 `main` 保持稳定、文档保持同步、测试结果可追踪，后续协作请按下面这套方式进行。

## 先看什么

开始改动前，建议先读这几份文档：

- 仓库入口：[README.md](README.md)
- 团队协作总览：[docs/TEAM_OPERATING_MODEL.md](docs/TEAM_OPERATING_MODEL.md)
- 开发流程：[docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)
- V1 退出清单：[docs/plans/v1_exit_checklist.md](docs/plans/v1_exit_checklist.md)
- 测试回归清单：[docs/testing/v1_regression_checklist.md](docs/testing/v1_regression_checklist.md)

## 分支策略

- `main`
  - 当前稳定基线
  - 应保持可运行、可验证、可对外查看
- `codex/<topic>`
  - 从 `main` 拉出的功能、修复或文档分支
  - 每个分支只处理一个清晰主题

建议命名示例：

- `codex/cloudkit-repository`
- `codex/fix-order-empty-state`
- `codex/repo-polish`

除紧急修复外，不建议直接在 `main` 上持续开发。

## 推荐工作流

1. 从最新 `main` 创建分支
2. 在分支上完成代码、测试和文档更新
3. 本地完成最小验证
4. 提交并推送分支
5. 发起 Pull Request
6. 完成 review 后再合并回 `main`

如果这次变更影响产品规则、状态流转或角色权限，除了代码本身，还要同步更新对应文档。

## 文档同步要求

下列情况必须同步更新文档：

- 新增或调整产品能力
- 改动订单状态、角色权限、空态或错误提示
- 改动运行方式、测试方式、环境要求
- 改动团队协作流程

常见更新入口：

- 对外展示与运行说明：[README.md](README.md)
- 产品范围与验收：[docs/plans/v1_scope_and_acceptance.md](docs/plans/v1_scope_and_acceptance.md)
- 设计规范：[docs/design/v1_experience_spec.md](docs/design/v1_experience_spec.md)
- 开发规范：[docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)
- 测试回归：[docs/testing/v1_regression_checklist.md](docs/testing/v1_regression_checklist.md)

## 开发规则

- 业务规则集中在 `AppStore`，不要把状态流转或权限判断散落到 View。
- 公共 UI 组件优先放在 `Features/Shared`，避免重复实现。
- 新增字段、状态或主要交互时，要同步更新测试和文档。
- 保存失败、加载失败、非法流转都必须可见，不能静默吞掉。

## 提交规范

提交信息保持简短、明确、可追踪，优先使用“模块前缀 + 动词”的方式。

示例：

- `appstore: tighten request transition guards`
- `cookbook: refine filter summary and empty states`
- `docs: add public repo contribution guide`

一个提交尽量只表达一类完整改动，不要把不相关的修改混在同一次提交里。

## Pull Request 规范

PR 描述至少回答这些问题：

- 这次改了什么
- 为什么要改
- 用户会感知到什么变化
- 风险点在哪里
- 怎么验证
- 是否更新了相关文档

如果改动涉及 UI，建议附截图或简短录屏说明。  
如果改动涉及状态机、权限或持久化，需要在描述里明确回归了哪些路径。

仓库已提供 PR 模板：

- [.github/pull_request_template.md](.github/pull_request_template.md)

## 本地验证要求

发起 PR 前，默认至少完成下面两类中的对应项：

### 文档或轻量改动
- 自查链接、命令、路径是否有效
- 在 PR 描述里说明为什么不需要运行应用级测试

### 代码改动
- 跑 `swiftc -typecheck`
- 优先跑完整 `xcodebuild test`
- 如果环境受阻，至少补齐 P0 自动化或手工回归记录

推荐命令见：[docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)

当前仓库没有 GitHub Actions 自动 CI，所以本地验证结果就是最重要的工程证据。

## Review 关注点

这类项目的 review 默认优先看这些内容：

- 是否破坏现有点菜闭环
- 是否绕开了 `AppStore` 的统一状态收口
- 是否引入新的非法状态路径
- 是否让普通成员意外获得做饭成员能力
- 是否遗漏空态、错误态或持久化边界
- 是否缺测试或文档同步

## 合并前检查

合并回 `main` 前，至少确认：

- 相关代码已通过本地验证
- 必要文档已更新
- 关键路径已回归
- 工作区干净，没有临时调试遗留
- PR 描述能让后来者快速理解这次变更

如果你不确定某次改动属于产品决策、设计决策还是工程决策，优先把问题写进 PR 描述，而不是把不确定性留在代码里。
