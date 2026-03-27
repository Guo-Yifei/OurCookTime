import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    
    private var activeKitchenRequests: [MealRequest] {
        store.kitchenBoardRequests.filter(\.status.isActive)
    }
    
    private var primaryActionTitle: String {
        if store.canCurrentMemberManageOrders {
            return activeKitchenRequests.isEmpty ? "查看点菜工作台" : "去处理待办请求"
        }
        return store.recipes.isEmpty ? "去看家庭菜单" : "去挑今天想吃的菜"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    welcomeCard
                    if store.canCurrentMemberManageOrders {
                        activeRequestsSection
                        recommendedSection
                        everydaySection
                    } else {
                        recommendedSection
                        everydaySection
                        activeRequestsSection
                    }
                }
                .padding(20)
            }
            .background(Color.kitchenBackground.ignoresSafeArea())
            .navigationTitle("家的厨房")
        }
    }

    private var welcomeCard: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("今晚吃什么？")
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        Text("\(store.currentMember.name)，这是今天的家庭菜单和点菜情况。")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.kitchenAccent)
                }

                HStack(spacing: 12) {
                    statBlock(number: "\(store.recipes.count)", label: "家庭菜谱")
                    statBlock(number: "\(store.activeRequestCount)", label: "进行中点菜")
                    statBlock(number: store.topRecipeTitle, label: "最受欢迎")
                }

                Button {
                    if store.canCurrentMemberManageOrders {
                        store.selectedTab = .requests
                    } else {
                        store.selectedTab = .cookbook
                    }
                } label: {
                    Label(primaryActionTitle, systemImage: "arrow.right")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.kitchenAccent))
                }
                .buttonStyle(.plain)
                
                Button {
                    if store.canCurrentMemberManageOrders {
                        store.selectedTab = .cookbook
                    } else {
                        store.selectedTab = .requests
                    }
                } label: {
                    Label(store.canCurrentMemberManageOrders ? "去家庭菜单补菜" : "查看我的点菜状态", systemImage: "chevron.right")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.kitchenAccent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var recommendedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("今日推荐", subtitle: "结合家里常做和最近被点得多的菜")

            if store.recommendedRecipes.isEmpty {
                EmptyStateCard(
                    title: "还没有可推荐的菜",
                    message: store.canCurrentMemberEditRecipes ? "先新增几道家里常做的菜，首页才会慢慢变成真正可用的家庭菜单。" : "等做饭成员先补几道常做菜后，这里会显示更适合今天吃的推荐。",
                    actionTitle: store.canCurrentMemberEditRecipes ? "去家庭菜单" : nil,
                    systemImage: "book.closed"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(store.recommendedRecipes.prefix(4), id: \.id) { recipe in
                            NavigationLink {
                                RecipeDetailView(recipe: recipe)
                            } label: {
                                VStack(alignment: .leading, spacing: 12) {
                                    RecipeArt(symbol: recipe.coverSymbol)
                                    Text(recipe.title)
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text(recipe.summary)
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    HStack {
                                        Label("\(recipe.prepMinutes) 分钟", systemImage: "clock")
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        if recipe.isEveryday {
                                            TagChip(title: "适合日常")
                                        }
                                    }
                                }
                                .padding(16)
                                .frame(width: 244, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .fill(Color.kitchenSurface)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var activeRequestsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("今晚有人想吃", subtitle: "待处理或正在制作的点菜请求")

            if activeKitchenRequests.isEmpty {
                EmptyStateCard(
                    title: "今晚还没有新请求",
                    message: store.canCurrentMemberManageOrders ? "现在没有待处理点菜。你可以先去家庭菜单补充常做菜，或者稍后再看工作台。" : "现在没有待处理点菜。你可以先去家庭菜单看看今天想吃什么。",
                    actionTitle: "去家庭菜单",
                    systemImage: "list.clipboard"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ForEach(activeKitchenRequests.prefix(3), id: \.id) { request in
                    KitchenCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(store.recipe(for: request.recipeID)?.title ?? "未知菜品")
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                Spacer()
                                StatusBadge(status: request.status)
                            }

                            if let desiredAt = request.desiredAt {
                                Text("\(store.memberName(for: request.requestedByID)) 想在 \(desiredAt.formatted(date: .omitted, time: .shortened)) 吃")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("\(store.memberName(for: request.requestedByID)) 未指定想吃时间，由做饭成员统一安排。")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            if !request.note.isEmpty {
                                Text("备注：\(request.note)")
                                    .font(.system(.subheadline, design: .rounded))
                            }
                        }
                    }
                }

                Button {
                    store.selectedTab = .requests
                } label: {
                    Text(store.canCurrentMemberManageOrders ? "打开点菜工作台" : "当前身份仅可查看点菜状态")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.kitchenAccent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var everydaySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("家常快选", subtitle: "适合日常做、打开就能点的菜")

            let everydayRecipes = store.recipes.filter(\.isEveryday).prefix(3)

            if everydayRecipes.isEmpty {
                EmptyStateCard(
                    title: "还没有家常快选",
                    message: "等菜单里有标记为“适合日常做”的菜后，这里会成为最快的点菜入口。",
                    actionTitle: "去家庭菜单",
                    systemImage: "fork.knife"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ForEach(everydayRecipes, id: \.id) { recipe in
                    NavigationLink {
                        RecipeDetailView(recipe: recipe)
                    } label: {
                        KitchenCard {
                            HStack(spacing: 14) {
                                RecipeArt(symbol: recipe.coverSymbol, compact: true)
                                    .frame(width: 86)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(recipe.title)
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text(recipe.summary)
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    HStack(spacing: 8) {
                                        TagChip(title: recipe.categories.first?.title ?? "家常菜")
                                        Text("\(recipe.prepMinutes) 分钟")
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func statBlock(number: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(number)
                .font(.system(.title3, design: .rounded).weight(.bold))
            Text(label)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.kitchenCard)
        )
    }
}
