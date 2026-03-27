# MyCookTime

一个给 2-6 位家庭成员使用的 iPhone 小应用原型。它把“家庭菜谱库”和“家庭点菜系统”合在一起，让家里常做饭的人维护菜谱，其他成员像看菜单一样浏览并点菜，做饭的人再决定是否接单、开始做、完成做饭。

当前仓库提供的是一个可以直接在 Xcode 中运行的 SwiftUI 原型：

- 已包含完整闭环：菜谱浏览、收藏、点菜、订单状态流转、做饭工作台、家庭成员切换。
- 已包含本地持久化：首次启动会自动生成一份家庭演示数据，之后所有操作都会保存到本地 JSON。
- 架构上已为多人同步预留接口：后续把 `LocalJSONKitchenRepository` 换成 `CloudKitKitchenRepository`，界面层不需要重写。

## 为什么这样设计

这个产品不是社区，也不是外卖平台，而是一个家庭内部的小系统。所以技术方案和交互策略都要围绕下面几点展开：

- 用户少：2-6 人，不需要复杂权限和组织管理。
- 场景高频但轻量：一天打开几次，每次 10 秒到 2 分钟。
- 以“今晚吃什么”为核心，而不是以复杂内容创作为核心。
- 需要长期沉淀家庭饮食记忆，但不应该让维护成本太高。

## 当前原型包含什么

### 1. 首页

- 今日推荐：根据常做菜和点菜次数做轻量推荐。
- 家庭摘要：菜谱总数、活跃请求数、最受欢迎菜。
- 今晚有人想吃：展示当前待处理或制作中的点菜请求。
- 家常快选：把适合日常做的菜放在更高位置。

### 2. 家庭菜单

- 浏览全部菜谱。
- 按分类过滤：家常菜、快手菜、汤类、面食、下饭菜、治愈系。
- 查看菜品详情：食材、步骤、时间、标签。
- 收藏常吃菜。
- 做饭成员可新增菜谱。

### 3. 点菜与订单

- 家庭成员可以点某道菜，并附带备注和想吃时间。
- 做饭成员在“厨房工作台”查看请求。
- 支持状态流转：
  - `待接单`
  - `已接单`
  - `稍后做`
  - `制作中`
  - `已完成`
  - `这次不做`

### 4. 家庭空间

- 切换成员身份，便于原型阶段模拟不同家庭成员。
- 查看家庭邀请码。
- 查看收藏菜谱。
- 查看家庭饮食积累数据。

## 技术方案

### 客户端

- `Swift + SwiftUI`
- 单向数据流：`AppStore` 统一管理页面状态和用户动作
- 轻量仓储层：`KitchenRepository`
- 本地原型实现：`LocalJSONKitchenRepository`

### 多人同步推荐方案

正式进入家庭多人测试时，推荐接入 `CloudKit`，原因如下：

- iOS 原生能力，减少外部服务依赖。
- 很适合小规模私人数据同步。
- 和推送通知、Apple ID 生态整合自然。
- 不需要自己维护服务器。

建议做法：

- `Household`、`Recipe`、`MealRequest` 映射到 CloudKit Record。
- 用家庭邀请码完成加入家庭。
- 用 `CKQuerySubscription` 推送新点菜和状态变更。
- 本地仍保留 JSON/缓存层，保证弱网可用。

## 项目结构

```text
MyCookTime/
├── README.md
├── docs/
│   ├── PROJECT_PLAN.md
│   └── TEAM_OPERATING_MODEL.md
├── scripts/
│   └── generate_app_icons.swift
├── MyCookTime.xcodeproj/
└── MyCookTime/
    ├── MyCookTimeApp.swift
    ├── App/
    │   └── AppStore.swift
    ├── Domain/
    │   └── Models.swift
    ├── Data/
    │   ├── KitchenRepository.swift
    │   └── LocalJSONKitchenRepository.swift
    ├── Features/
    │   ├── Shared/
    │   │   └── RootView.swift
    │   ├── Home/
    │   │   └── HomeView.swift
    │   ├── Cookbook/
    │   │   └── CookbookView.swift
    │   ├── Orders/
    │   │   └── OrdersView.swift
    │   └── Profile/
    │       └── ProfileView.swift
    └── Resources/
        └── Assets.xcassets
```

## 团队协作与文档入口

- 团队协作总览：[docs/TEAM_OPERATING_MODEL.md](docs/TEAM_OPERATING_MODEL.md)
- 产品规划与里程碑：[docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md)
- PM 职责与 V1 范围：[docs/roles/pm.md](docs/roles/pm.md)、[docs/plans/v1_scope_and_acceptance.md](docs/plans/v1_scope_and_acceptance.md)
- V1 退出清单（收口标准）：[docs/plans/v1_exit_checklist.md](docs/plans/v1_exit_checklist.md)
- 设计职责与体验规范：[docs/roles/design.md](docs/roles/design.md)、[docs/design/v1_experience_spec.md](docs/design/v1_experience_spec.md)
- 开发职责与工作流：[docs/roles/engineering.md](docs/roles/engineering.md)、[docs/engineering/development_workflow.md](docs/engineering/development_workflow.md)
- 测试职责与回归清单：[docs/roles/qa.md](docs/roles/qa.md)、[docs/testing/v1_regression_checklist.md](docs/testing/v1_regression_checklist.md)

## 从 0 开始运行

### 运行前准备

你需要：

- 一台 Mac
- 已安装完整 Xcode
- 一个 iPhone 模拟器，或者一台真机 iPhone

本机如果已经安装了 Xcode，但命令行仍指向 Command Line Tools，可以先执行：

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

如果你不想改系统默认值，也可以直接双击打开工程文件：

- `MyCookTime.xcodeproj`

### 用 Xcode 运行到模拟器

1. 用 Xcode 打开 `MyCookTime.xcodeproj`
2. 在顶部选择 Scheme：`MyCookTime`
3. 选择一个 iPhone 模拟器，例如 `iPhone 16`
4. 按左上角的 Run 按钮，或者快捷键 `Command + R`
5. 第一次启动会看到演示数据：
   - 家庭成员：妈妈、爸爸、我
   - 菜谱：红烧排骨、番茄炒蛋、青椒肉丝、牛肉面、炖鸡汤
   - 几条示例点菜请求

### 在真机安装测试

1. 用数据线连接 iPhone
2. 在 Xcode 左上角把运行目标切到你的 iPhone
3. 第一次运行时，进入 Target 的 `Signing & Capabilities`
4. 选择你的 Apple ID Team
5. 保持 Bundle Identifier 唯一，例如：

```text
com.yourname.MyCookTime
```

6. 点击 Run，Xcode 会把 App 安装到手机
7. 手机上如果提示“未受信任的开发者”，进入：

```text
设置 -> 通用 -> VPN 与设备管理 -> 信任开发者
```

### 如何验证主要流程

第一次打开后，建议按下面顺序走一遍：

1. 在“家庭空间”页切换到 `我`
2. 去“家庭菜单”打开一道菜，例如 `番茄炒蛋`
3. 点击 `点这道菜`
4. 填写备注，例如 `少辣，今晚想吃`
5. 提交后进入“点菜与订单”页，确认状态为 `待接单`
6. 再去“家庭空间”切换到 `妈妈`
7. 打开“点菜与订单 -> 做饭工作台`
8. 依次点击：
   - `接单`
   - `开始做饭`
   - `已完成`
9. 再切回 `我`，确认订单状态已经变更

这样就验证了一个完整闭环。

## 本地数据保存在哪里

这个原型当前会把数据保存到 App 的本地沙盒 `Application Support/MyCookTime/household.json`。

对新手来说，你可以这样理解：

- 如果只是继续日常测试，不需要管它
- 如果想完全重置演示数据，最简单的方法是删除 App 后重新运行
- 如果以后接入 CloudKit，就会把这层本地 JSON 替换为“本地缓存 + 云同步”

## 新手测试清单

### 手动功能测试

- 首页是否显示推荐菜和活跃请求
- 菜单页是否可按分类筛选
- 菜谱详情页是否能看到食材和步骤
- 收藏按钮是否生效
- 做饭成员是否可以新增菜谱
- 点菜提交后，订单是否出现在列表
- 做饭工作台是否可以推进订单状态
- 切换成员后，`我点的` 内容是否变化
- 退出 App 再重进，数据是否还在

### 异常测试

- 备注为空时能否正常点菜
- 新增菜谱时如果没有步骤或食材，保存按钮应不可点
- 非做饭成员进入工作台时，应提示不要处理订单

## V1 当前验证状态（2026-03-27）

- 功能闭环、状态机、权限和核心空态已收口到 V1 范围内。
- `swiftc -typecheck`（iOS target）可稳定运行，用于快速拦截 Swift 编译级问题。
- `xcodebuild build-for-testing` 已能走到 `CompileAssetCatalogVariant`，但当前机器只有 iOS 26.2 simulator runtime，缺少与 Xcode 26.4 SDK 匹配的 runtime，因此 `actool` 报 `No simulator runtime version from ["23C54"] available to use with iphonesimulator SDK version 23E237`。
- 在 runtime 补齐前，按以下顺序验证：先跑 typecheck，再执行 QA 最小回归路径，最后记录环境阻塞与本轮验证结果。

完整出门条件见：[docs/plans/v1_exit_checklist.md](docs/plans/v1_exit_checklist.md)。  
回归执行细则见：[docs/testing/v1_regression_checklist.md](docs/testing/v1_regression_checklist.md)。

## 以后怎么继续扩展

优先级建议如下：

1. 接入 `CloudKit`，实现多设备同步
2. 接入推送通知，处理新点菜和订单完成提醒
3. 加入 `PhotosPicker`，支持拍照或从相册选菜图
4. 加入“今日菜单”与“本周常做”推荐逻辑
5. 加入“食材清单联动”，把多道点菜自动合并成采购清单

## 详细产品与架构说明

见：

- [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md)
