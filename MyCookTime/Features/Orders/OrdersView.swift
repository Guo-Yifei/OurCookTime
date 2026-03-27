import SwiftUI

private enum OrdersMode: String, CaseIterable, Identifiable {
    case mine = "我点的"
    case kitchen = "做饭工作台"

    var id: String { rawValue }
}

struct OrdersView: View {
    @EnvironmentObject private var store: AppStore
    @State private var mode: OrdersMode = .mine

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
                    KitchenCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(store.recipe(for: request.recipeID)?.title ?? "未知菜品")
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
                                Text("想吃时间：未指定，由做饭成员统一安排")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            if !request.note.isEmpty {
                                Text("备注：\(request.note)")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            if let cookID = request.assignedCookID {
                                Text("当前处理人：\(store.memberName(for: cookID))")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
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
                    KitchenCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(store.recipe(for: request.recipeID)?.title ?? "未知菜品")
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                    Text("点菜人：\(store.memberName(for: request.requestedByID))")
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
                                Text("这条请求没有指定时间，可以按厨房节奏安排。")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            if !request.note.isEmpty {
                                Text("备注：\(request.note)")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            if let cookID = request.assignedCookID {
                                Text("接单人：\(store.memberName(for: cookID))")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            actionRow(for: request)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func actionRow(for request: MealRequest) -> some View {
        let transitions = store.availableTransitions(for: request)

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
            switch request.status {
            case .pending:
                HStack(spacing: 10) {
                    actionButton("接单", fill: Color.kitchenAccent) {
                        store.updateRequest(request, to: .accepted)
                    }
                    actionButton("稍后做", fill: Color.gray.opacity(0.15), foreground: .primary) {
                        store.updateRequest(request, to: .snoozed)
                    }
                    actionButton("这次不做", fill: Color.red.opacity(0.12), foreground: .red) {
                        store.updateRequest(request, to: .declined)
                    }
                }

            case .accepted, .snoozed:
                HStack(spacing: 10) {
                    actionButton("开始做饭", fill: Color.kitchenOlive) {
                        store.updateRequest(request, to: .cooking)
                    }
                    actionButton("回到待处理", fill: Color.gray.opacity(0.15), foreground: .primary) {
                        store.updateRequest(request, to: .pending)
                    }
                }

            case .cooking:
                HStack(spacing: 10) {
                    actionButton("已完成", fill: Color.kitchenOlive) {
                        store.updateRequest(request, to: .completed)
                    }
                    actionButton("改为稍后", fill: Color.gray.opacity(0.15), foreground: .primary) {
                        store.updateRequest(request, to: .snoozed)
                    }
                }

            case .completed, .declined:
                EmptyView()
            }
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
