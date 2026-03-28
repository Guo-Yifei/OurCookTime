import SwiftUI

private enum OrdersMode: String, CaseIterable, Identifiable {
    case mine = "我点的"
    case kitchen = "做饭工作台"

    var id: String { rawValue }
}

struct OrdersView: View {
    @EnvironmentObject private var store: AppStore
    @State private var mode: OrdersMode = .mine
    
    private let unspecifiedDesiredTimeText = "未指定想吃时间，由做饭成员统一安排。"

    private var preferredMode: OrdersMode {
        store.canCurrentMemberManageOrders ? .kitchen : .mine
    }

    private var availableModes: [OrdersMode] {
        store.canCurrentMemberManageOrders ? OrdersMode.allCases : [.mine]
    }

    private var boardRequests: [MealRequest] {
        store.kitchenBoardRequests.filter(\.status.isActive)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if availableModes.count > 1 {
                        Picker("订单视图", selection: $mode) {
                            ForEach(availableModes) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    } else {
                        KitchenCard {
                            Text(store.kitchenBoardSummaryText())
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if mode == .mine || !store.canCurrentMemberManageOrders {
                        myOrdersSection
                    } else {
                        kitchenBoardSection
                    }
                }
                .padding(20)
            }
            .background(Color.kitchenBackground.ignoresSafeArea())
            .navigationTitle("点菜与订单")
            .task {
                if mode != preferredMode {
                    mode = preferredMode
                }
            }
            .onChange(of: store.currentMember.id) { _, _ in
                mode = preferredMode
            }
        }
    }

    private var myOrdersSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("我的点菜", subtitle: "从发起请求到完成做饭的完整状态")
            
            if !store.canCurrentMemberManageOrders {
                KitchenCard {
                    Label("当前身份不能处理厨房工作台，仅可查看“我点的”状态。", systemImage: "person.crop.circle.badge.exclamationmark")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            if store.myRequests.isEmpty {
                EmptyStateCard(
                    title: "还没有点菜记录",
                    message: "去家庭菜单挑一道想吃的菜，提交后这里会持续显示处理进度。",
                    actionTitle: "去家庭菜单",
                    systemImage: "cart.badge.plus"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ForEach(store.myRequests, id: \.id) { request in
                    MyOrderCard(
                        request: request,
                        recipeTitle: store.recipe(for: request.recipeID)?.title ?? "未知菜品",
                        cookName: request.assignedCookID.map(store.memberName(for:)),
                        unspecifiedDesiredTimeText: unspecifiedDesiredTimeText
                    )
                }
            }
        }
    }

    private var kitchenBoardSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("厨房工作台", subtitle: "给做饭的人集中处理今天的点菜请求")

            KitchenCard {
                Text(store.kitchenBoardSummaryText())
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            if boardRequests.isEmpty {
                EmptyStateCard(
                    title: "暂时没有待处理请求",
                    message: "现在没人点菜。你可以先去菜单补充常做菜，或者稍后回来查看。",
                    actionTitle: store.canCurrentMemberEditRecipes ? "去家庭菜单" : nil,
                    systemImage: "list.clipboard"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ForEach(boardRequests, id: \.id) { request in
                    KitchenBoardOrderCard(
                        request: request,
                        recipeTitle: store.recipe(for: request.recipeID)?.title ?? "未知菜品",
                        requesterName: store.memberName(for: request.requestedByID),
                        cookName: request.assignedCookID.map(store.memberName(for:)),
                        unspecifiedDesiredTimeText: unspecifiedDesiredTimeText
                    ) {
                        actionRow(for: request)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func actionRow(for request: MealRequest) -> some View {
        let transitions = store.availableTransitions(for: request)
        let primaryTransition = primaryTransition(for: request.status, available: transitions)

        if transitions.isEmpty {
            switch request.status {
            case .completed:
                Text("这道菜已经完成，可以继续处理下一条请求。")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(.secondary)
            case .declined:
                Text("这条请求已经结束，不再显示处理按钮。")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(.secondary)
            default:
                EmptyView()
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                if let primaryTransition {
                    let style = transitionStyle(for: primaryTransition)
                    actionButton(transitionTitle(for: primaryTransition), fill: style.fill, foreground: style.foreground) {
                        store.updateRequest(request, to: primaryTransition)
                    }
                }
                
                let secondaryTransitions = transitions.filter { $0 != primaryTransition }
                if !secondaryTransitions.isEmpty {
                    Menu {
                        ForEach(secondaryTransitions, id: \.self) { target in
                            Button(transitionTitle(for: target)) {
                                store.updateRequest(request, to: target)
                            }
                        }
                    } label: {
                        Label("更多操作", systemImage: "ellipsis.circle")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                
                if let hint = primaryActionHint(for: request.status) {
                    Text(hint)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    private func primaryTransition(for status: RequestStatus, available: [RequestStatus]) -> RequestStatus? {
        switch status {
        case .pending:
            if available.contains(.accepted) { return .accepted }
        case .accepted, .snoozed:
            if available.contains(.cooking) { return .cooking }
        case .cooking:
            if available.contains(.completed) { return .completed }
        case .completed, .declined:
            break
        }
        return available.first
    }
    
    private func transitionTitle(for status: RequestStatus) -> String {
        switch status {
        case .pending:
            return "回到待处理"
        case .accepted:
            return "接单"
        case .snoozed:
            return "稍后做"
        case .cooking:
            return "开始做饭"
        case .completed:
            return "标记完成"
        case .declined:
            return "这次不做"
        }
    }
    
    private func transitionStyle(for status: RequestStatus) -> (fill: Color, foreground: Color) {
        switch status {
        case .accepted:
            return (Color.kitchenAccent, .white)
        case .cooking, .completed:
            return (Color.kitchenOlive, .white)
        case .declined:
            return (Color.red.opacity(0.12), .red)
        case .pending, .snoozed:
            return (Color.gray.opacity(0.15), .primary)
        }
    }
    
    private func primaryActionHint(for status: RequestStatus) -> String? {
        switch status {
        case .pending:
            return "建议先接单，再安排制作节奏。"
        case .accepted, .snoozed:
            return "建议尽快开始做饭，减少家人等待。"
        case .cooking:
            return "完成后请及时标记，让点菜人看到最新状态。"
        case .completed, .declined:
            return nil
        }
    }

    private func actionButton(_ title: String, fill: Color, foreground: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(fill)
                )
                .foregroundStyle(foreground)
        }
        .buttonStyle(.plain)
    }
}

private struct MyOrderCard: View {
    let request: MealRequest
    let recipeTitle: String
    let cookName: String?
    let unspecifiedDesiredTimeText: String

    var body: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(recipeTitle)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                        Text(request.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    StatusBadge(status: request.status)
                }

                if let desiredAt = request.desiredAt {
                    Text("想吃时间：\(desiredAt.formatted(date: .omitted, time: .shortened))")
                        .font(.system(.subheadline, design: .rounded))
                } else {
                    Text(unspecifiedDesiredTimeText)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                if !request.note.isEmpty {
                    Text("备注：\(request.note)")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                if let cookName {
                    Text("当前处理人：\(cookName)")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct KitchenBoardOrderCard<ActionContent: View>: View {
    let request: MealRequest
    let recipeTitle: String
    let requesterName: String
    let cookName: String?
    let unspecifiedDesiredTimeText: String
    @ViewBuilder let actionContent: () -> ActionContent

    var body: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(recipeTitle)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                        Text("点菜人：\(requesterName)")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    StatusBadge(status: request.status)
                }

                if let desiredAt = request.desiredAt {
                    Text("希望在 \(desiredAt.formatted(date: .abbreviated, time: .shortened)) 吃")
                        .font(.system(.subheadline, design: .rounded))
                } else {
                    Text(unspecifiedDesiredTimeText)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                if !request.note.isEmpty {
                    Text("备注：\(request.note)")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                if let cookName {
                    Text("接单人：\(cookName)")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                actionContent()
            }
        }
    }
}
