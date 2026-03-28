import Foundation
import SwiftUI

enum RootTab: Hashable {
    case home
    case cookbook
    case requests
    case profile
}

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var snapshot: HouseholdSnapshot = DemoSeed.snapshot()
    @Published var selectedTab: RootTab = .home
    @Published private(set) var isLoaded = false
    @Published var errorMessage: String?

    private let repository: any KitchenRepository
    private var didLoad = false

    init(repository: any KitchenRepository = LocalJSONKitchenRepository()) {
        self.repository = repository
    }

    var household: Household {
        snapshot.household
    }

    var currentMember: FamilyMember {
        if let selectedMember = household.members.first(where: { $0.id == snapshot.selectedMemberID }) {
            return selectedMember
        }

        return household.members.first ?? DemoSeed.snapshot().household.members[0]
    }

    var canCurrentMemberEditRecipes: Bool {
        currentMember.role.canEditRecipes
    }

    var canCurrentMemberManageOrders: Bool {
        currentMember.role.canManageOrders
    }

    var recipes: [Recipe] {
        sortedRecipes(from: household.recipes)
    }

    var myRequests: [MealRequest] {
        sortedMyRequests(from: household.requests, currentMemberID: currentMember.id)
    }

    var kitchenBoardRequests: [MealRequest] {
        sortedKitchenBoardRequests(from: household.requests)
    }

    var favoriteRecipes: [Recipe] {
        favoriteRecipes(for: currentMember, in: recipes)
    }

    var recommendedRecipes: [Recipe] {
        let requestCounts = requestCountsByRecipe(from: household.requests)
        return recipes.sorted { lhs, rhs in
            recommendationScore(for: lhs, requestCounts: requestCounts) >
            recommendationScore(for: rhs, requestCounts: requestCounts)
        }
    }

    var activeRequestCount: Int {
        requestStatusMetrics(from: household.requests).active
    }

    var completedRequestCount: Int {
        requestStatusMetrics(from: household.requests).completed
    }

    var topRecipeTitle: String {
        let counts = requestCountsByRecipe(from: household.requests)
        let top = household.recipes.max { counts[$0.id, default: 0] < counts[$1.id, default: 0] }
        return top?.title ?? "暂无"
    }

    func loadIfNeeded() async {
        guard !didLoad else {
            isLoaded = true
            return
        }
        didLoad = true

        do {
            let loaded = try await repository.load()
            if loaded.household.members.isEmpty {
                errorMessage = "本地数据损坏，已回退到演示数据。"
            }
            snapshot = normalized(loaded)
        } catch {
            errorMessage = "加载本地数据失败，已回退到演示数据。"
            snapshot = DemoSeed.snapshot()
        }

        isLoaded = true
    }

    func memberName(for id: String?) -> String {
        household.members.first(where: { $0.id == id })?.name ?? "未指定"
    }

    func recipe(for id: String) -> Recipe? {
        household.recipes.first(where: { $0.id == id })
    }

    func isFavorite(_ recipe: Recipe) -> Bool {
        currentMember.favoriteRecipeIDs.contains(recipe.id)
    }

    func switchMember(to member: FamilyMember) {
        snapshot.selectedMemberID = member.id
        persist()
    }

    @discardableResult
    func toggleFavorite(recipe: Recipe) -> Bool {
        guard self.recipe(for: recipe.id) != nil else {
            errorMessage = "这道菜已经不存在了，请重新选择。"
            return false
        }

        guard let memberIndex = snapshot.household.members.firstIndex(where: { $0.id == currentMember.id }) else {
            return false
        }

        if snapshot.household.members[memberIndex].favoriteRecipeIDs.contains(recipe.id) {
            snapshot.household.members[memberIndex].favoriteRecipeIDs.removeAll { $0 == recipe.id }
        } else {
            snapshot.household.members[memberIndex].favoriteRecipeIDs.append(recipe.id)
        }
        persist()
        return true
    }

    @discardableResult
    func addRecipe(from draft: RecipeDraft) -> Bool {
        guard canCurrentMemberEditRecipes else {
            errorMessage = "当前身份无权新增菜谱。"
            return false
        }

        guard draft.canSave else {
            errorMessage = "菜谱信息不完整，无法保存。"
            return false
        }

        let recipe = Recipe(
            id: UUID().uuidString,
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            summary: draft.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "家庭新菜谱" : draft.summary.trimmingCharacters(in: .whitespacesAndNewlines),
            coverSymbol: draft.coverSymbol,
            categories: Array(draft.selectedCategories).sorted { $0.title < $1.title },
            ingredientLines: draft.ingredientLines,
            steps: draft.steps,
            prepMinutes: draft.prepMinutes,
            tags: draft.tags,
            isEveryday: draft.isEveryday,
            createdByMemberID: currentMember.id,
            lastCookedAt: nil
        )

        snapshot.household.recipes.insert(recipe, at: 0)
        persist()
        return true
    }

    @discardableResult
    func createMealRequest(for recipe: Recipe, note: String, desiredAt: Date?) -> Bool {
        guard self.recipe(for: recipe.id) != nil else {
            errorMessage = "这道菜已经不存在了，请重新选择。"
            return false
        }

        let request = MealRequest(
            id: UUID().uuidString,
            recipeID: recipe.id,
            requestedByID: currentMember.id,
            assignedCookID: nil,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            desiredAt: desiredAt,
            status: .pending,
            createdAt: Date(),
            updatedAt: Date()
        )

        snapshot.household.requests.insert(request, at: 0)
        selectedTab = .requests
        persist()
        return true
    }

    func updateRequest(_ request: MealRequest, to status: RequestStatus) {
        guard let index = snapshot.household.requests.firstIndex(where: { $0.id == request.id }) else {
            errorMessage = "这条点菜请求已经不存在了。"
            return
        }

        guard canCurrentMemberManageOrders else {
            errorMessage = "当前身份不能处理点菜请求，请切换到做饭成员。"
            return
        }

        let currentStatus = snapshot.household.requests[index].status
        guard currentStatus.canTransition(to: status) else {
            errorMessage = "当前状态不能执行这个操作。"
            return
        }

        snapshot.household.requests[index].status = status
        snapshot.household.requests[index].updatedAt = Date()

        if status == .pending {
            snapshot.household.requests[index].assignedCookID = nil
        } else {
            snapshot.household.requests[index].assignedCookID = currentMember.id
        }

        if status == .completed,
           let recipeIndex = snapshot.household.recipes.firstIndex(where: { $0.id == request.recipeID }) {
            snapshot.household.recipes[recipeIndex].lastCookedAt = Date()
        }

        persist()
    }

    func availableTransitions(for request: MealRequest) -> [RequestStatus] {
        guard canCurrentMemberManageOrders else {
            return []
        }

        guard let existingRequest = snapshot.household.requests.first(where: { $0.id == request.id }) else {
            return []
        }

        return existingRequest.status.allowedNextStates
    }

    func kitchenBoardSummaryText() -> String {
        guard canCurrentMemberManageOrders else {
            return "当前身份以查看个人点菜状态为主。切换到做饭成员后，才能处理厨房工作台里的请求。"
        }

        let activeCount = activeRequestCount
        if activeCount == 0 {
            return "现在没有待处理请求，可以先去菜单里补充菜谱，或者等家人来点菜。"
        }

        return "现在有 \(activeCount) 条待处理请求，优先处理最靠近用餐时间的那几条。"
    }

    private func persist() {
        persist(snapshot)
    }

    private func persist(_ snapshot: HouseholdSnapshot) {
        Task {
            do {
                try await repository.save(snapshot)
            } catch {
                await MainActor.run {
                    self.errorMessage = "保存失败，请稍后再试。"
                }
            }
        }
    }

    private func normalized(_ snapshot: HouseholdSnapshot) -> HouseholdSnapshot {
        guard !snapshot.household.members.isEmpty else {
            return DemoSeed.snapshot()
        }

        var normalizedSnapshot = snapshot
        let validRecipeIDs = Set(normalizedSnapshot.household.recipes.map(\.id))
        let validMemberIDs = Set(normalizedSnapshot.household.members.map(\.id))

        normalizedSnapshot.household.members = normalizedMembers(
            normalizedSnapshot.household.members,
            validRecipeIDs: validRecipeIDs
        )
        normalizedSnapshot.household.requests = normalizedRequests(
            normalizedSnapshot.household.requests,
            validRecipeIDs: validRecipeIDs,
            validMemberIDs: validMemberIDs
        )
        normalizedSnapshot.selectedMemberID = normalizedSelectedMemberID(
            selectedMemberID: normalizedSnapshot.selectedMemberID,
            members: normalizedSnapshot.household.members
        )
        return normalizedSnapshot
    }

    private func sortedRecipes(from recipes: [Recipe]) -> [Recipe] {
        recipes.sorted { lhs, rhs in
            if lhs.isEveryday != rhs.isEveryday {
                return lhs.isEveryday && !rhs.isEveryday
            }
            return lhs.title.localizedCompare(rhs.title) == .orderedAscending
        }
    }

    private func sortedMyRequests(from requests: [MealRequest], currentMemberID: String) -> [MealRequest] {
        requests
            .filter { $0.requestedByID == currentMemberID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func sortedKitchenBoardRequests(from requests: [MealRequest]) -> [MealRequest] {
        requests.sorted { lhs, rhs in
            if lhs.status.isActive != rhs.status.isActive {
                return lhs.status.isActive && !rhs.status.isActive
            }
            return (lhs.desiredAt ?? .distantFuture) < (rhs.desiredAt ?? .distantFuture)
        }
    }

    private func favoriteRecipes(for member: FamilyMember, in recipes: [Recipe]) -> [Recipe] {
        let favorites = Set(member.favoriteRecipeIDs)
        return recipes.filter { favorites.contains($0.id) }
    }

    private func requestCountsByRecipe(from requests: [MealRequest]) -> [String: Int] {
        Dictionary(grouping: requests, by: \.recipeID).mapValues(\.count)
    }

    private func requestStatusMetrics(from requests: [MealRequest]) -> (active: Int, completed: Int) {
        var active = 0
        var completed = 0

        for request in requests {
            if request.status.isActive {
                active += 1
            }
            if request.status == .completed {
                completed += 1
            }
        }

        return (active: active, completed: completed)
    }

    private func recommendationScore(for recipe: Recipe, requestCounts: [String: Int]) -> Int {
        var total = requestCounts[recipe.id, default: 0] * 10
        if recipe.isEveryday {
            total += 4
        }
        if recipe.tags.contains(where: { $0.contains("快手") || $0.contains("常做") }) {
            total += 3
        }
        if recipe.lastCookedAt == nil {
            total += 2
        }
        return total
    }

    private func normalizedMembers(_ members: [FamilyMember], validRecipeIDs: Set<String>) -> [FamilyMember] {
        members.map { member in
            var member = member
            member.favoriteRecipeIDs = member.favoriteRecipeIDs.filter { validRecipeIDs.contains($0) }
            return member
        }
    }

    private func normalizedRequests(
        _ requests: [MealRequest],
        validRecipeIDs: Set<String>,
        validMemberIDs: Set<String>
    ) -> [MealRequest] {
        requests.compactMap { request in
            guard validRecipeIDs.contains(request.recipeID), validMemberIDs.contains(request.requestedByID) else {
                return nil
            }

            var request = request
            if let assignedCookID = request.assignedCookID, !validMemberIDs.contains(assignedCookID) {
                request.assignedCookID = nil
            }
            return request
        }
    }

    private func normalizedSelectedMemberID(
        selectedMemberID: String?,
        members: [FamilyMember]
    ) -> String? {
        guard members.contains(where: { $0.id == selectedMemberID }) else {
            return members.first?.id
        }
        return selectedMemberID ?? members.first?.id
    }
}
