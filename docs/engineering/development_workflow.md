# 开发工作流与规范

## 状态、权限与数据收口原则
- 业务规则统一放在 `AppStore`：订单流转、角色权限、空态判断都在状态层收口，View 只消费派生结果和 action。
- 订单状态机只能走合法路径：`待接单 -> 已接单 / 稍后做 / 这次不做`，`已接单 / 稍后做 -> 制作中 / 回到待接单`，`制作中 -> 已完成 / 稍后做`。
- 角色权限必须前置：只有做饭成员可管理订单或新增菜谱；普通成员入口隐藏或降级，不靠点击后报错。
- `desiredAt` 可为空：未指定时间要按“未指定”展示，不能用当前时间伪造有效值。
- 加载失败、保存失败、非法流转都必须可见，不能静默吞掉。

## 编码规范
- 共享组件放 `Features/Shared`，避免在各 Feature 重复复制卡片、空态和徽章。
- View 不直接写状态流转或权限判断，只调用 `AppStore` 的统一 action。
- 新增字段、状态或主要交互时，要同步更新模型、派生逻辑、测试和文档。
- 操作失败不自动关闭弹窗，只有成功时才 dismiss。

## 验证流程

### 快速类型检查

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc \
  -typecheck \
  -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator26.4.sdk \
  -target arm64-apple-ios17.0-simulator \
  -module-name OurCookTime \
  OurCookTime/OurCookTimeApp.swift \
  OurCookTime/App/AppStore.swift \
  OurCookTime/Domain/Models.swift \
  OurCookTime/Data/KitchenRepository.swift \
  OurCookTime/Data/LocalJSONKitchenRepository.swift \
  OurCookTime/Features/Shared/RootView.swift \
  OurCookTime/Features/Home/HomeView.swift \
  OurCookTime/Features/Cookbook/CookbookView.swift \
  OurCookTime/Features/Orders/OrdersView.swift \
  OurCookTime/Features/Profile/ProfileView.swift
```

### 完整测试

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild \
  -project OurCookTime.xcodeproj \
  -scheme OurCookTime \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.4' \
  -derivedDataPath /tmp/OurCookTimeDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  test
```

### 环境准备

如果新机器缺少匹配的 iOS Simulator runtime，可先执行：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild \
  -downloadPlatform iOS
```

然后再用：

```bash
xcodebuild -project OurCookTime.xcodeproj -scheme OurCookTime -showdestinations
```

确认可用模拟器列表。

## GitHub 协作基线
- `main` 作为当前可发布版本，只接收已完成验证的改动。
- 开发分支统一使用 `codex/<topic>`，例如 `codex/repo-polish`。
- 一个分支只处理一个明确主题，不把功能、重构、测试和文档无关改动混在一起。
- 提交信息保持简短、可读、能看出意图。

## 推荐提交流程
1. 从最新 `main` 拉出 `codex/<topic>` 分支。
2. 如果改动影响产品、设计、测试或对外说明，先更新对应文档。
3. 完成代码实现后先做本地自检，再整理 PR 描述。
4. 通过评审后再合并回 `main`。

详细仓库协作规范见：[CONTRIBUTING.md](../../CONTRIBUTING.md)。

## 提交前自检
- 跑 `swiftc -typecheck`；代码改动优先追加完整 `xcodebuild test`。
- 高风险改动走 QA P0 清单；自查状态、权限、空态和错误提示是否完整。
- 如果改动了运行方式、测试方式、产品行为或文档入口，同步更新对应 markdown。

## Pull Request 关注点
- 说明这次改动解决了什么问题、影响哪些角色、用户会看到什么变化。
- 记录本次验证结果；若构建因环境阻塞未完成，在描述中注明替代验证与阻塞原因。
- 合并前必须确认：未新增未审计的状态路径；错误提示、空态和无权限态仍在；文档与实现一致。
- 使用仓库模板组织 PR 描述：`.github/pull_request_template.md`。
