import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        TabView(selection: $store.selectedTab) {
            HomeView()
                .tabItem {
                    Label("首页", systemImage: "house.fill")
                }
                .tag(RootTab.home)

            CookbookView()
                .tabItem {
                    Label("菜单", systemImage: "book.closed.fill")
                }
                .tag(RootTab.cookbook)

            OrdersView()
                .tabItem {
                    Label("点菜", systemImage: "list.clipboard.fill")
                }
                .tag(RootTab.requests)

            ProfileView()
                .tabItem {
                    Label("家庭", systemImage: "person.2.fill")
                }
                .tag(RootTab.profile)
        }
        .tint(Color.kitchenAccent)
    }
}

extension Color {
    static let kitchenBackground = Color(red: 0.98, green: 0.96, blue: 0.92)
    static let kitchenSurface = Color.white
    static let kitchenCard = Color(red: 1.0, green: 0.97, blue: 0.93)
    static let kitchenAccent = Color(red: 0.84, green: 0.42, blue: 0.27)
    static let kitchenAccentLight = Color(red: 0.96, green: 0.82, blue: 0.72)
    static let kitchenOlive = Color(red: 0.42, green: 0.56, blue: 0.34)
    static let kitchenGold = Color(red: 0.92, green: 0.72, blue: 0.30)
}

struct KitchenCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.kitchenSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.black.opacity(0.04), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

struct SectionHeader: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(.title3, design: .rounded).weight(.bold))
            if let subtitle {
                Text(subtitle)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct RecipeArt: View {
    let symbol: String
    let compact: Bool

    init(symbol: String, compact: Bool = false) {
        self.symbol = symbol
        self.compact = compact
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.kitchenAccentLight, Color.kitchenCard],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: symbol)
                .font(.system(size: compact ? 24 : 42, weight: .semibold))
                .foregroundStyle(Color.kitchenAccent)
        }
        .frame(height: compact ? 64 : 168)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct StatusBadge: View {
    let status: RequestStatus

    var body: some View {
        Label(status.title, systemImage: iconName)
            .font(.system(.caption, design: .rounded).weight(.bold))
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(backgroundColor)
            )
            .foregroundStyle(foregroundColor)
    }

    private var backgroundColor: Color {
        switch status {
        case .pending:
            return Color.kitchenAccentLight
        case .accepted:
            return Color.kitchenGold.opacity(0.25)
        case .snoozed:
            return Color.gray.opacity(0.14)
        case .cooking:
            return Color.kitchenOlive.opacity(0.18)
        case .completed:
            return Color.kitchenOlive.opacity(0.2)
        case .declined:
            return Color.red.opacity(0.12)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case .pending, .accepted:
            return Color.kitchenAccent
        case .snoozed:
            return .secondary
        case .cooking, .completed:
            return Color.kitchenOlive
        case .declined:
            return .red
        }
    }

    private var iconName: String {
        switch status {
        case .pending:
            return "clock.badge.questionmark"
        case .accepted:
            return "checkmark.circle"
        case .snoozed:
            return "moon.zzz"
        case .cooking:
            return "flame"
        case .completed:
            return "checkmark.seal"
        case .declined:
            return "xmark.circle"
        }
    }
}

struct TagChip: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(.caption, design: .rounded).weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.kitchenBackground)
            )
            .foregroundStyle(Color.primary.opacity(0.8))
    }
}

struct MemberBadge: View {
    let member: FamilyMember
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: member.avatarSymbol)
                .font(.system(size: 14, weight: .semibold))
            VStack(alignment: .leading, spacing: 2) {
                Text(member.name)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                Text(member.role.title)
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isSelected ? Color.kitchenAccentLight : Color.kitchenBackground)
        )
        .foregroundStyle(isSelected ? Color.kitchenAccent : Color.primary)
    }
}

struct EmptyStateCard: View {
    let title: String
    let message: String
    let actionTitle: String?
    let systemImage: String
    let action: (() -> Void)?

    init(
        title: String,
        message: String,
        actionTitle: String? = nil,
        systemImage: String = "fork.knife.circle",
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 12) {
                Label(title, systemImage: systemImage)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(Color.primary)

                Text(message)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)

                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.kitchenAccent)
                        .buttonStyle(.plain)
                }
            }
        }
    }
}
