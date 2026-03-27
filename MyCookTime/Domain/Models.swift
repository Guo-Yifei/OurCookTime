import Foundation

enum HouseholdRole: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case cook
    case member
    case admin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cook:
            return "做饭担当"
        case .member:
            return "家庭成员"
        case .admin:
            return "家庭管理员"
        }
    }

    var canEditRecipes: Bool {
        self == .cook || self == .admin
    }

    var canManageOrders: Bool {
        self == .cook || self == .admin
    }
}

enum RecipeCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case homeStyle
    case quick
    case soup
    case noodles
    case braised
    case comfortFood

    var id: String { rawValue }

    var title: String {
        switch self {
        case .homeStyle:
            return "家常菜"
        case .quick:
            return "快手菜"
        case .soup:
            return "汤类"
        case .noodles:
            return "面食"
        case .braised:
            return "下饭菜"
        case .comfortFood:
            return "治愈系"
        }
    }
}

enum RequestStatus: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case pending
    case accepted
    case snoozed
    case cooking
    case completed
    case declined

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pending:
            return "待接单"
        case .accepted:
            return "已接单"
        case .snoozed:
            return "稍后做"
        case .cooking:
            return "制作中"
        case .completed:
            return "已完成"
        case .declined:
            return "这次不做"
        }
    }

    var isActive: Bool {
        switch self {
        case .pending, .accepted, .snoozed, .cooking:
            return true
        case .completed, .declined:
            return false
        }
    }

    var allowedNextStates: [RequestStatus] {
        switch self {
        case .pending:
            return [.accepted, .snoozed, .declined]
        case .accepted:
            return [.cooking, .pending]
        case .snoozed:
            return [.cooking, .pending]
        case .cooking:
            return [.completed, .snoozed]
        case .completed, .declined:
            return []
        }
    }

    func canTransition(to next: RequestStatus) -> Bool {
        allowedNextStates.contains(next)
    }
}

struct FamilyMember: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var role: HouseholdRole
    var avatarSymbol: String
    var favoriteRecipeIDs: [String]
}

struct Recipe: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var title: String
    var summary: String
    var coverSymbol: String
    var categories: [RecipeCategory]
    var ingredientLines: [String]
    var steps: [String]
    var prepMinutes: Int
    var tags: [String]
    var isEveryday: Bool
    var createdByMemberID: String
    var lastCookedAt: Date?
}

struct MealRequest: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var recipeID: String
    var requestedByID: String
    var assignedCookID: String?
    var note: String
    var desiredAt: Date?
    var status: RequestStatus
    var createdAt: Date
    var updatedAt: Date
}

struct Household: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var inviteCode: String
    var members: [FamilyMember]
    var recipes: [Recipe]
    var requests: [MealRequest]
}

struct HouseholdSnapshot: Codable, Hashable, Sendable {
    var household: Household
    var selectedMemberID: String?
}

struct RecipeDraft: Hashable, Sendable {
    var title: String = ""
    var summary: String = ""
    var coverSymbol: String = "fork.knife.circle.fill"
    var selectedCategories: Set<RecipeCategory> = [.homeStyle]
    var ingredientText: String = ""
    var stepText: String = ""
    var prepMinutes: Int = 20
    var tagsText: String = ""
    var isEveryday: Bool = true

    var ingredientLines: [String] {
        ingredientText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var steps: [String] {
        stepText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var tags: [String] {
        tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !ingredientLines.isEmpty &&
        !steps.isEmpty
    }
}
