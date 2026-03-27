# MyCookTime 团队协作总览

本仓库的团队运作遵循“产品→设计→技术→测试→发布”的轻量闭环，每个角色只负责自己的决策与交付，并把文档落在固定位置，方便串联和回溯。

## 角色与职责
- **PM**：定义版本范围、不做项、验收标准，维护产品文档。交付物：`docs/roles/pm.md`、`docs/plans/v1_scope_and_acceptance.md`。
- **Design**：信息架构、状态与空态规范、关键交互、文案基调。交付物：`docs/roles/design.md`、`docs/design/v1_experience_spec.md`。
- **Engineering**：架构边界、状态/权限规则、实现与代码规范，维护运行手册。交付物：`docs/roles/engineering.md`、`docs/engineering/development_workflow.md`。
- **QA**：测试策略、P0/P1 回归、自动化/手工用例、上线检查单。交付物：`docs/roles/qa.md`、`docs/testing/v1_regression_checklist.md`。
- **Docs/Ops**：维护 README 和团队协作文档，确保文档入口清晰、信息最新；协调版本对外发布所需的信息和路径。交付物：`README.md`、`docs/TEAM_OPERATING_MODEL.md`。

## 工作流（适用于每个需求或版本）
1. **需求收敛**：PM 更新/确认 `docs/PROJECT_PLAN.md` 中的范围与验收标准。
2. **设计输出**：Design 给出页面/状态规范与空态文案，并在文档中标明入口和差异化处理（做饭成员 vs 普通成员）。
3. **技术方案**：Engineering 收口状态机、权限规则、数据持久化与错误处理边界，给出改动清单与风险。
4. **开发并行**：UI 和 Data 按既定边界实现；任何业务规则只收口在 `AppStore`/数据层，不分散到 View。
5. **测试校验**：QA 先跑 P0 流程，再补针对性回归；重要改动后必须回归状态流转、权限、持久化。
6. **集成与发布**：Docs/Ops 更新 README 的文档入口，PM/Engineering 共同确认验收，QA 过签后再对外。

## 文档位置与维护人
- 仓库入口与运行指南：`[README.md](/Users/guoyifei/Desktop/MyCookTime/README.md)` — 维护人：Docs/Ops
- 产品规划与验收：`[docs/PROJECT_PLAN.md](/Users/guoyifei/Desktop/MyCookTime/docs/PROJECT_PLAN.md)` — 维护人：PM
- PM 角色与版本范围：`[docs/roles/pm.md](/Users/guoyifei/Desktop/MyCookTime/docs/roles/pm.md)`、`[docs/plans/v1_scope_and_acceptance.md](/Users/guoyifei/Desktop/MyCookTime/docs/plans/v1_scope_and_acceptance.md)` — 维护人：PM
- 设计角色与体验规范：`[docs/roles/design.md](/Users/guoyifei/Desktop/MyCookTime/docs/roles/design.md)`、`[docs/design/v1_experience_spec.md](/Users/guoyifei/Desktop/MyCookTime/docs/design/v1_experience_spec.md)` — 维护人：Design
- 开发角色与工作流：`[docs/roles/engineering.md](/Users/guoyifei/Desktop/MyCookTime/docs/roles/engineering.md)`、`[docs/engineering/development_workflow.md](/Users/guoyifei/Desktop/MyCookTime/docs/engineering/development_workflow.md)` — 维护人：Engineering
- 测试角色与回归清单：`[docs/roles/qa.md](/Users/guoyifei/Desktop/MyCookTime/docs/roles/qa.md)`、`[docs/testing/v1_regression_checklist.md](/Users/guoyifei/Desktop/MyCookTime/docs/testing/v1_regression_checklist.md)` — 维护人：QA
- 团队协作总览（本文）：`[docs/TEAM_OPERATING_MODEL.md](/Users/guoyifei/Desktop/MyCookTime/docs/TEAM_OPERATING_MODEL.md)` — 维护人：Docs/Ops

## 沟通与决策原则
- 任何影响业务规则的改动，必须先过 PM/Tech/QA 三角确认。
- View 层不私自改状态和权限判断，只调用 `AppStore`/数据层的统一入口。
- 新增接口或持久化变更，需要同步 QA 更新测试点。
- 文档更新与代码改动同步进行：合并前 README 和相关文档必须能反映本次变更。

## 提交与版本管理（配合后续 Git 流程）
- 在本地按功能/修复建分支（建议前缀 `codex/feature-xxx` 或 `codex/fix-xxx`）。
- 每次合并前确保：关键路径手工回归通过、相关文档已更新、没有未解释的错误提示或空态缺失。
- 保持提交信息清晰，包含变更意图与范围；不要压缩无关改动到同一次提交。
