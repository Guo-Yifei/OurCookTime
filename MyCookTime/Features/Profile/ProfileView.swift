import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    familyCard
                    currentIdentityCard
                    memberSwitcher
                    favoritesSection
                    statsSection
                }
                .padding(20)
            }
            .background(Color.kitchenBackground.ignoresSafeArea())
            .navigationTitle("家庭空间")
        }
    }

    private var familyCard: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(store.household.name)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                Text("这是一个只给家人使用的小厨房系统。大家可以共享菜谱、相互点菜，再由做饭的人统一处理。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    stat(number: "\(store.household.members.count)", label: "家庭成员")
                    stat(number: store.household.inviteCode, label: "家庭邀请码")
                }
            }
        }
    }

    private var memberSwitcher: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("切换查看身份", subtitle: "原型阶段用它模拟不同家庭成员进入 App")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.household.members, id: \.id) { member in
                        Button {
                            store.switchMember(to: member)
                        } label: {
                            MemberBadge(member: member, isSelected: store.currentMember.id == member.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var currentIdentityCard: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("当前身份：\(store.currentMember.name)", systemImage: store.currentMember.avatarSymbol)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                Text(store.currentMember.role.canManageOrders ? "你现在会看到做饭成员的入口和可执行操作。" : "你现在看到的是普通家庭成员视角，主要任务是浏览菜单、收藏和点菜。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("我的收藏", subtitle: "常想吃或常做的菜放这里")

            if store.favoriteRecipes.isEmpty {
                EmptyStateCard(
                    title: "还没有收藏菜谱",
                    message: "去家庭菜单逛一逛，遇到常想吃或常做的菜，点一下心形按钮就会收藏到这里。",
                    actionTitle: "去家庭菜单",
                    systemImage: "heart"
                ) {
                    store.selectedTab = .cookbook
                }
            } else {
                ForEach(store.favoriteRecipes, id: \.id) { recipe in
                    KitchenCard {
                        HStack(spacing: 14) {
                            RecipeArt(symbol: recipe.coverSymbol, compact: true)
                                .frame(width: 84)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(recipe.title)
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                Text(recipe.summary)
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
    }

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("家庭饮食记录", subtitle: "随着使用时间增长，这里会越来越像家里的饮食记忆库")

            KitchenCard {
                VStack(alignment: .leading, spacing: 12) {
                    stat(number: "\(store.recipes.count)", label: "累计菜谱")
                    stat(number: "\(store.completedRequestCount)", label: "已完成点菜")
                    stat(number: store.topRecipeTitle, label: "当前最受欢迎")
                }
            }
        }
    }

    private func stat(number: String, label: String) -> some View {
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
