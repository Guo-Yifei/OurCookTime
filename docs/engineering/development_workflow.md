# 开发工作流与规范

## 状态/权限/数据收口原则
- 业务规则统一在 AppStore：订单流转、角色权限、空态判断都在状态层收口，视图只消费 `availableTransitions`、`canCurrentMemberManageOrders` 等派生结果。
- 订单状态机（唯一合法路径）：待接单 → 已接单/稍后做/这次不做；已接单/稍后做 → 制作中/回到待接单；制作中 → 已完成/稍后做；已完成、这次不做为终态。
- 角色权限：只有做饭成员/管理员可管理订单或新增菜谱；普通成员入口隐藏或降级，不靠事后报错。
- 想吃时间可为空：`MealRequest.desiredAt` 可为 nil，UI 按“未指定”展示，不用当前时间填充。
- 数据可靠性：加载/保存失败必须可见；持久化失败不静默；损坏数据自动回退演示数据并修正选中成员，过滤掉失效的成员/菜谱引用。

## 编码规范
- 共享组件放 `Features/Shared`，避免在各 Feature 复制空态/徽章/卡片。
- 不在视图层写状态流转/权限判断的分支；所有按钮只调用 AppStore 的 action。
- 新增字段或状态需同时更新模型、AppStore 派生属性、测试和空态展示。
- 失败不自动关闭弹窗：只有 action 成功才 dismiss（已在点菜、收藏、建菜谱里执行）。

## 验证流程
- 快速类型检查（已获批前缀，可直接用）：  
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer /Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc -typecheck -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator26.4.sdk -target arm64-apple-ios17.0-simulator -module-name MyCookTime MyCookTime/MyCookTimeApp.swift MyCookTime/App/AppStore.swift MyCookTime/Domain/Models.swift MyCookTime/Data/KitchenRepository.swift MyCookTime/Data/LocalJSONKitchenRepository.swift MyCookTime/Features/Shared/RootView.swift MyCookTime/Features/Home/HomeView.swift MyCookTime/Features/Cookbook/CookbookView.swift MyCookTime/Features/Orders/OrdersView.swift MyCookTime/Features/Profile/ProfileView.swift`
- 构建现状：`xcodebuild` 已能走到资源编译，但本机缺 iOS Simulator runtime，`actool` 报无可用 runtime；待环境补齐后恢复 `xcodebuild -scheme MyCookTime build` / `build-for-testing`。
- 单测优先级：先补 AppStore 单测（成员切换、收藏、建菜谱、建/改请求、非法流转、持久化失败、可选 desiredAt）。UI 测试待模拟器恢复。
- 回归检查重点：状态机合法性、角色入口显隐、空态/错误提示、持久化后重启数据一致性。

## Git 协作（为推 GitHub 做准备）
- 分支：`codex/<topic>`，如 `codex/v1-state-fixes`。
- 提交信息：简短祈使句，可加模块前缀，如 `appstore: guard transitions for cook role`。
- 提交前自检：跑上面的 typecheck；高风险改动走 QA P0 清单；自查状态/权限/空态展示。
- 合并前必须确认：未新增未审计的状态路径；错误提示/空态仍在；若构建因环境阻塞（如缺 runtime），在描述中注明。
- 不回退他人改动；修改同一文件前先阅读最新状态，必要时在提交说明里标注协作点。***
