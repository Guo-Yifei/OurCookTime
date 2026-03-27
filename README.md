# OurCookTime

一个面向家庭内部使用的 iPhone 应用原型，用来把“家里会做什么”和“今天想吃什么”放进同一个协作流程里。

当前仓库名是 `OurCookTime`，Xcode 工程、Target 和应用内命名仍为 `MyCookTime`。这不是两个不同项目，而是同一个 SwiftUI 应用在仓库层和工程层的命名差异。

## 项目状态

- V1 已完成，核心闭环已经跑通。
- 当前版本支持本地 JSON 持久化，首次启动会自动生成一组家庭演示数据。
- 自动化验证已通过：`MyCookTimeTests` 共 `21 tests, 0 failures`。
- 当前仓库是可直接用 Xcode 打开并运行的 SwiftUI iPhone 项目。

## 这个项目解决什么问题

很多家庭每天都会遇到同样的问题：

- 会做饭的人不知道别人今天想吃什么。
- 想吃的人只能靠口头提需求，容易遗漏，也没有后续状态反馈。
- 家里常做的菜散落在记忆里，缺少一个长期可复用的家庭菜单。

`OurCookTime` 的目标不是做菜谱社区，也不是做外卖平台，而是把家庭内部“点菜 -> 处理 -> 完成”的小闭环做顺。

## 核心功能

### 家庭菜谱库
- 浏览全部菜谱，按分类筛选家里常做的菜。
- 查看菜谱详情，包括食材、步骤、时长和标签。
- 收藏常吃菜，形成个人偏好入口。
- 做饭成员可以新增菜谱，持续沉淀家庭菜单。

### 点菜与状态流转
- 家庭成员可以从菜谱详情直接发起点菜请求。
- 点菜可附带备注，`想吃时间` 为可选项。
- 做饭成员在厨房工作台集中处理请求。
- 当前支持的状态包括：`待接单`、`已接单`、`稍后做`、`制作中`、`已完成`、`这次不做`。

### 家庭协作体验
- 支持切换家庭成员身份，模拟不同角色的真实使用场景。
- 首页优先展示活跃请求、今日推荐和下一步动作。
- 普通成员与做饭成员看到的入口和操作权限不同。
- 关键空态、无权限态和错误提示已经纳入 V1。

### 本地数据保留
- 所有核心操作都会保存到本地 JSON。
- 重启 App 后，成员、菜谱、收藏和请求状态都会保留。
- 本地数据损坏时会自动回退到演示数据，并修正失效引用。

## 技术栈与架构

- `Swift + SwiftUI`
- 中心状态层：`AppStore`
- 数据访问边界：`KitchenRepository`
- 当前仓储实现：`LocalJSONKitchenRepository`
- 测试：`XCTest`

当前版本是本地优先原型，没有后端服务，也没有多设备同步。仓库已经为后续扩展预留了仓储层边界，后面如果进入家庭多人真实使用阶段，可以把本地仓储替换成云端实现，而不需要重写 UI。

## 项目结构

```text
OurCookTime/
├── README.md
├── CONTRIBUTING.md
├── .github/
│   └── pull_request_template.md
├── docs/
│   ├── PROJECT_PLAN.md
│   ├── TEAM_OPERATING_MODEL.md
│   ├── design/
│   ├── engineering/
│   ├── plans/
│   ├── roles/
│   └── testing/
├── scripts/
│   └── generate_app_icons.swift
├── MyCookTime.xcodeproj/
├── MyCookTime/
│   ├── MyCookTimeApp.swift
│   ├── App/
│   ├── Data/
│   ├── Domain/
│   ├── Features/
│   └── Resources/
└── MyCookTimeTests/
    └── AppStoreTests.swift
```

几个关键入口：

- 应用入口：[MyCookTime/MyCookTimeApp.swift](MyCookTime/MyCookTimeApp.swift)
- 根状态层：[MyCookTime/App/AppStore.swift](MyCookTime/App/AppStore.swift)
- 仓储协议：[MyCookTime/Data/KitchenRepository.swift](MyCookTime/Data/KitchenRepository.swift)
- 本地实现：[MyCookTime/Data/LocalJSONKitchenRepository.swift](MyCookTime/Data/LocalJSONKitchenRepository.swift)

## 在本地运行

### 环境要求

- macOS
- Xcode
- 一个可用的 iPhone Simulator，或者一台真机 iPhone

### 运行步骤

1. 用 Xcode 打开 [MyCookTime.xcodeproj](MyCookTime.xcodeproj)
2. 选择 Scheme：`MyCookTime`
3. 选择一个 iPhone 模拟器，例如 `iPhone 17 Pro`
4. 按 `Command + R`

首次启动会自动生成演示家庭数据，包括家庭成员、菜谱和示例请求，方便直接验证完整流程。

### 如何快速验证产品闭环

1. 在“家庭空间”切换到普通成员，例如 `我`
2. 进入“家庭菜单”，打开一道菜并点击 `点这道菜`
3. 提交请求后，去“点菜与订单”确认状态为 `待接单`
4. 切换到做饭成员，例如 `妈妈`
5. 在“点菜与订单 -> 做饭工作台”中依次执行接单、开始做饭、完成
6. 再切回请求发起者，确认状态已同步变化

## 运行测试

推荐使用 Xcode 或命令行执行完整测试。

### 完整测试

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild \
  -project MyCookTime.xcodeproj \
  -scheme MyCookTime \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.4' \
  -derivedDataPath /tmp/MyCookTimeDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  test
```

### 快速类型检查

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc \
  -typecheck \
  -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator26.4.sdk \
  -target arm64-apple-ios17.0-simulator \
  -module-name MyCookTime \
  MyCookTime/MyCookTimeApp.swift \
  MyCookTime/App/AppStore.swift \
  MyCookTime/Domain/Models.swift \
  MyCookTime/Data/KitchenRepository.swift \
  MyCookTime/Data/LocalJSONKitchenRepository.swift \
  MyCookTime/Features/Shared/RootView.swift \
  MyCookTime/Features/Home/HomeView.swift \
  MyCookTime/Features/Cookbook/CookbookView.swift \
  MyCookTime/Features/Orders/OrdersView.swift \
  MyCookTime/Features/Profile/ProfileView.swift
```

如果新机器缺少匹配的 iOS Simulator runtime，可以先执行：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild \
  -downloadPlatform iOS
```

## 本地数据说明

当前版本会把数据保存到 App 沙盒中的 `Application Support/MyCookTime/household.json`。

- 想保留测试数据：直接继续使用即可
- 想回到初始演示状态：删除 App 后重新运行
- 想进入多人同步阶段：后续可用云端仓储替换当前本地实现

## 文档入口

- 产品规划：[docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md)
- 团队协作总览：[docs/TEAM_OPERATING_MODEL.md](docs/TEAM_OPERATING_MODEL.md)
- V1 范围与验收：[docs/plans/v1_scope_and_acceptance.md](docs/plans/v1_scope_and_acceptance.md)
- V1 退出清单：[docs/plans/v1_exit_checklist.md](docs/plans/v1_exit_checklist.md)
- 设计规范：[docs/design/v1_experience_spec.md](docs/design/v1_experience_spec.md)
- 开发流程：[docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)
- 测试回归清单：[docs/testing/v1_regression_checklist.md](docs/testing/v1_regression_checklist.md)
- 贡献说明：[CONTRIBUTING.md](CONTRIBUTING.md)

## GitHub 协作方式

本仓库默认采用：

- `main` 作为可发布基线
- `codex/<topic>` 作为功能或修复分支
- 通过 Pull Request 合并

详细规范见：[CONTRIBUTING.md](CONTRIBUTING.md)

## Roadmap

### 已完成的 V1
- 家庭菜谱浏览、分类、详情
- 收藏
- 点菜请求创建
- 厨房工作台与状态流转
- 家庭成员切换
- 本地 JSON 持久化
- 核心单测与回归清单

### 下一阶段重点
- 继续拆分大视图与公共组件，降低维护成本
- 补充更多 UI 层验证
- 评估接入云同步能力
- 继续打磨首页、菜单页和工作台的细节体验

## 贡献与协作

如果你准备继续开发这个仓库，建议先读：

- [CONTRIBUTING.md](CONTRIBUTING.md)
- [docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)

当前推荐的协作方式是：`main` 保持稳定，开发从 `codex/<topic>` 分支开始，变更通过 PR 收口，文档和测试与代码同步更新。
