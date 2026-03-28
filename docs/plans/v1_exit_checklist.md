# V1 退出清单（PM/QA/Engineering 联合执行）

> 目标：给团队一个可直接执行的 V1 收口标准，避免“感觉差不多”就结束。

## 使用方式
- 每次准备宣布 V1 完成时，按顺序检查 Gate 1-4。
- 任一 Gate 未通过，V1 不能标记为 `Done`。
- 若因环境阻塞无法完成完整构建链，可标记为 `Soft Done（环境待解）`，但不能标记为 `Release Ready`。

## Gate 1：产品与体验闭环
- [ ] 主路径完整可走：浏览菜谱 -> 点菜 -> 工作台处理 -> 状态回传 -> 重启后数据保留。
- [ ] 角色边界正确：普通成员无处理订单入口，做饭成员可完整处理请求。
- [ ] 核心空态和无权限态完整：无菜谱、无收藏、无请求、无待处理、无权限查看工作台。
- [ ] 关键文案一致：状态文案、未指定时间文案、角色限制文案在 Home/Orders/Cookbook 语义一致。

负责人：PM + Design

## Gate 2：工程可交付性
- [ ] `swiftc -typecheck`（iOS target）通过。
- [ ] `xcodebuild -scheme OurCookTime build-for-testing` 可执行并通过；若失败需记录失败阶段与原因。
- [ ] 状态机和权限规则仍集中在 `AppStore`，未新增绕过状态层的视图逻辑。
- [ ] 保存/加载失败仍可见，未出现静默失败回归。

负责人：Engineering

## Gate 3：测试与回归
- [ ] 自动化覆盖通过 P0：成员切换、收藏、建菜谱、建请求、合法/非法状态流、权限校验、保存失败。
- [ ] 手工最小回归路径 1-8 全量通过（见 QA 清单）。
- [ ] 若改动数据层，补跑 Repository 路径验证（首次启动、已有数据、损坏数据降级）。
- [ ] 缺陷已记录并关联处理结论（修复/延期/不做）。

负责人：QA + Engineering

## Gate 4：文档与版本就绪
- [ ] README、开发流程、QA 清单与当前实现一致。
- [ ] 若存在已知阻塞（如 simulator runtime），文档中有明确说明与替代验证方案；若阻塞已解除，文档需同步验证结论。
- [ ] Git 工作区干净，可复现当前版本；提交信息可读，便于后续推 GitHub。
- [ ] 本轮决议与未完成项已记录，下一轮行动明确。

负责人：PM + QA

## 决策规则（必须显式写结论）
- `Done`：Gate 1-4 全通过，且构建/测试链可执行。
- `Soft Done（环境待解）`：Gate 1/3/4 通过，Gate 2 仅因环境阻塞未通过，且阻塞已文档化。
- `Not Done`：任一核心功能或回归 Gate 未通过。

## 本轮执行记录（模板）
| 日期 | 结论 | 未通过项 | 阻塞原因 | Owner | 下一步 |
| --- | --- | --- | --- | --- | --- |
| 2026-03-27 | Soft Done（环境待解） | Gate 2: xcodebuild build-for-testing | 本机仅有 iOS 26.2 simulator runtime（`23C54`），缺少与 Xcode 26.4 SDK（`23E237`）匹配的 runtime，`actool` 在资源编译阶段失败 | Engineering | 补齐匹配 runtime 后复跑 build-for-testing 与 XCTest |
| 2026-03-27 | Done | 无 | 已通过 `xcodebuild -downloadPlatform iOS` 补齐 iOS 26.4 runtime，并完成 `xcodebuild test`（21 tests passed） | Engineering + QA | 整理分支并准备推送 GitHub |
