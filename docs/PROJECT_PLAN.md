# OurCookTime 项目方案

## 1. 产品定位

`OurCookTime` 是一个“家庭厨房协作系统”。

它不是公开社区，不是外卖平台，也不是复杂的美食内容产品。它解决的是家庭内部一个长期存在的小问题：

- 家里有人经常做饭
- 家里有人只负责吃
- 大家每天都在问“今天吃什么”

所以这个产品要同时承担三种角色：

- 家庭菜谱库
- 家庭点餐系统
- 家庭做饭协作工具

## 2. MVP 目标

第一阶段的目标不是做“大而全”的家庭平台，而是把下面这条链路跑通：

1. 做饭的人维护菜谱
2. 家人浏览菜谱
3. 家人发起点菜请求
4. 做饭的人处理请求
5. 完成后回传状态
6. 数据长期沉淀为家庭饮食记忆

如果这条闭环稳定，产品就已经有价值。

## 3. 用户角色

### 做饭成员

- 维护菜谱
- 查看点菜请求
- 接单、延期、拒绝、完成

### 普通家庭成员

- 浏览菜谱
- 收藏常吃菜
- 发起点菜请求
- 查看自己点菜的状态

### 家庭管理员

MVP 阶段可与做饭成员合并，后续如有必要再拆分。

## 4. 关键用户流程

```mermaid
flowchart TD
    A["做饭成员新增菜谱"] --> B["家庭菜单形成"]
    B --> C["成员浏览菜单"]
    C --> D["发起点菜请求"]
    D --> E["厨房工作台收到请求"]
    E --> F["接单 / 稍后做 / 不做"]
    F --> G["开始做饭"]
    G --> H["标记已完成"]
    H --> I["点菜成员看到结果"]
    I --> J["沉淀为饮食记录"]
```

## 5. 信息架构

### 首页

- 家庭摘要
- 今日推荐
- 活跃请求
- 家常快选

### 家庭菜单

- 菜谱列表
- 分类过滤
- 菜谱详情
- 新增菜谱

### 点菜与订单

- 我点的
- 厨房工作台

### 家庭空间

- 家庭成员
- 当前身份
- 收藏
- 家庭饮食记录

## 6. 数据模型

```mermaid
erDiagram
    HOUSEHOLD ||--o{ FAMILY_MEMBER : contains
    HOUSEHOLD ||--o{ RECIPE : stores
    HOUSEHOLD ||--o{ MEAL_REQUEST : tracks
    FAMILY_MEMBER ||--o{ MEAL_REQUEST : creates
    FAMILY_MEMBER ||--o{ RECIPE : writes
    RECIPE ||--o{ MEAL_REQUEST : requested_as
```

### Household

- `id`
- `name`
- `inviteCode`
- `members`
- `recipes`
- `requests`

### FamilyMember

- `id`
- `name`
- `role`
- `avatarSymbol`
- `favoriteRecipeIDs`

### Recipe

- `id`
- `title`
- `summary`
- `coverSymbol`
- `categories`
- `ingredientLines`
- `steps`
- `prepMinutes`
- `tags`
- `isEveryday`
- `createdByMemberID`
- `lastCookedAt`

### MealRequest

- `id`
- `recipeID`
- `requestedByID`
- `assignedCookID`
- `note`
- `desiredAt`
- `status`
- `createdAt`
- `updatedAt`

## 7. 状态设计

订单状态流转如下：

```text
待接单 -> 已接单 -> 制作中 -> 已完成
待接单 -> 稍后做 -> 制作中
待接单 -> 这次不做
```

设计原则：

- 状态少而明确
- 用户一眼能懂
- 方便做通知和统计

## 8. 客户端架构

采用轻量但可扩展的三层结构：

### Domain

负责业务实体和枚举：

- `Recipe`
- `MealRequest`
- `FamilyMember`
- `Household`

### Data

负责数据来源抽象：

- `KitchenRepository` 作为统一接口
- `LocalJSONKitchenRepository` 作为当前实现
- 未来扩展 `CloudKitKitchenRepository`

### App / Features

负责状态管理和页面：

- `AppStore` 统一处理加载、保存、用户动作
- 各 Feature 只关心展示和交互

## 9. 为什么先做本地原型

因为当前阶段最重要的是验证：

- 页面结构是否顺手
- 家人是否容易理解
- 点菜闭环是否自然
- 菜谱维护是否省事

所以原型先用本地 JSON，而不是一开始就上云。

这能带来几个好处：

- 开发速度快
- 本地调试简单
- 不受账号、权限、网络影响
- 用户流程可以先打磨清楚

等流程稳定后，再把仓储层替换为云同步实现。

## 10. 推荐的正式技术实现

当你准备给 2-6 位家庭成员真实使用时，建议升级为下面这套方案：

### iOS

- Swift
- SwiftUI
- Observation / ObservableObject
- async/await

### 数据同步

- CloudKit

推荐原因：

- 对 iPhone 用户天然友好
- 不需要自己买服务器
- 很适合小规模私人共享数据
- 后续可接入远程推送提醒

### 通知

- 本地通知：提醒查看做饭状态
- CloudKit 推送：新点菜、订单完成、菜谱更新

## 11. 未来扩展路线

### Phase 1：当前仓库原型

- 本地菜谱
- 本地点菜
- 本地订单流转
- 成员切换模拟

### Phase 2：家庭同步版

- CloudKit 同步
- 家庭邀请码加入
- 真实多设备共享

### Phase 3：更完整的家庭厨房助手

- 菜品图片上传
- 每周菜单
- 采购清单
- 做饭提醒
- 最受欢迎菜分析

## 12. 可维护性设计原则

- 模型简单，优先可读
- 仓储层与界面层解耦
- 页面按功能拆分，而不是按技术细节拆分
- 所有核心动作收口到 `AppStore`
- 后续接云时只替换 `Repository`

## 13. 新手部署建议

如果你是第一次做 iPhone App，建议按这个顺序推进：

1. 先在模拟器跑通当前原型
2. 再安装到自己的 iPhone
3. 再让家人体验流程和页面是否容易理解
4. 根据反馈删减和调整交互
5. 最后再接入 CloudKit 做多人同步

这个顺序是最省时间的。先打磨产品，再补基础设施，而不是反过来。
