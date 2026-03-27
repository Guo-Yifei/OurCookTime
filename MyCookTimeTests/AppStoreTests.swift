import XCTest
@testable import MyCookTime

@MainActor
final class AppStoreTests: XCTestCase {
    func testSwitchMemberUpdatesCurrentMemberAndPersistsSelection() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()
        let cook = store.household.members.first(where: { $0.role == .cook })

        XCTAssertNotNil(cook)

        store.switchMember(to: try XCTUnwrap(cook))

        XCTAssertEqual(store.currentMember.id, cook?.id)
        XCTAssertEqual(await repository.latestSavedSnapshot()?.selectedMemberID, cook?.id)
    }

    func testToggleFavoriteOnlyUpdatesCurrentMember() async throws {
        let snapshot = DemoSeed.snapshot()
        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let currentMemberID = store.currentMember.id
        let otherMember = try XCTUnwrap(store.household.members.first(where: { $0.id != currentMemberID }))
        let recipe = try XCTUnwrap(store.recipes.first)
        let wasFavorite = store.isFavorite(recipe)
        let otherBefore = otherMember.favoriteRecipeIDs

        store.toggleFavorite(recipe: recipe)

        XCTAssertNotEqual(store.isFavorite(recipe), wasFavorite)
        let savedSnapshot = try XCTUnwrap(await repository.latestSavedSnapshot())
        let savedCurrent = try XCTUnwrap(savedSnapshot.household.members.first(where: { $0.id == currentMemberID }))
        let savedOther = try XCTUnwrap(savedSnapshot.household.members.first(where: { $0.id == otherMember.id }))

        XCTAssertEqual(savedOther.favoriteRecipeIDs, otherBefore)
        XCTAssertEqual(savedCurrent.favoriteRecipeIDs.contains(recipe.id), !wasFavorite)
    }

    func testCreateMealRequestAddsPendingRequestAndSelectsOrdersTab() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let recipe = try XCTUnwrap(store.recipes.first)
        let desiredAt = Date(timeIntervalSince1970: 1_715_000_000)
        store.createMealRequest(for: recipe, note: " 少辣 ", desiredAt: desiredAt)

        let newRequest = try XCTUnwrap(store.household.requests.first)
        XCTAssertEqual(newRequest.recipeID, recipe.id)
        XCTAssertEqual(newRequest.requestedByID, store.currentMember.id)
        XCTAssertEqual(newRequest.status, .pending)
        XCTAssertEqual(newRequest.note, "少辣")
        XCTAssertEqual(newRequest.desiredAt, desiredAt)
        XCTAssertEqual(store.selectedTab, .requests)
        XCTAssertEqual(await repository.saveCallCount, 1)
    }

    func testCreateMealRequestAllowsMissingDesiredTime() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let recipe = try XCTUnwrap(store.recipes.first)
        store.createMealRequest(for: recipe, note: "", desiredAt: nil)

        let newRequest = try XCTUnwrap(store.household.requests.first)
        XCTAssertNil(newRequest.desiredAt)
        XCTAssertEqual(newRequest.status, .pending)
    }

    func testUpdateRequestCompletesLegalTransitionsAndUpdatesRecipeTimestamp() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()
        let cook = try XCTUnwrap(store.household.members.first(where: { $0.role.canManageOrders }))
        let request = try XCTUnwrap(store.household.requests.first(where: { $0.status == .pending }))

        store.switchMember(to: cook)
        store.updateRequest(request, to: .accepted)
        let acceptedRequest = try XCTUnwrap(store.household.requests.first(where: { $0.id == request.id }))
        XCTAssertEqual(acceptedRequest.status, .accepted)
        XCTAssertEqual(acceptedRequest.assignedCookID, cook.id)

        store.updateRequest(acceptedRequest, to: .cooking)
        let cookingRequest = try XCTUnwrap(store.household.requests.first(where: { $0.id == request.id }))
        XCTAssertEqual(cookingRequest.status, .cooking)

        store.updateRequest(cookingRequest, to: .completed)
        let completedRequest = try XCTUnwrap(store.household.requests.first(where: { $0.id == request.id }))
        XCTAssertEqual(completedRequest.status, .completed)

        let updatedRecipe = try XCTUnwrap(store.household.recipes.first(where: { $0.id == request.recipeID }))
        XCTAssertNotNil(updatedRecipe.lastCookedAt)
    }

    func testUpdateRequestRejectsUnauthorizedMember() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let member = try XCTUnwrap(store.household.members.first(where: { !$0.role.canManageOrders }))
        let request = try XCTUnwrap(store.household.requests.first(where: { $0.status == .pending }))

        store.switchMember(to: member)
        store.updateRequest(request, to: .accepted)

        let unchangedRequest = try XCTUnwrap(store.household.requests.first(where: { $0.id == request.id }))
        XCTAssertEqual(unchangedRequest.status, .pending)
        XCTAssertEqual(store.errorMessage, "当前身份不能处理点菜请求，请切换到做饭成员。")
    }

    func testUpdateRequestRejectsIllegalTransition() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let cook = try XCTUnwrap(store.household.members.first(where: { $0.role.canManageOrders }))
        let request = try XCTUnwrap(store.household.requests.first(where: { $0.status == .pending }))

        store.switchMember(to: cook)
        store.updateRequest(request, to: .completed)

        let unchangedRequest = try XCTUnwrap(store.household.requests.first(where: { $0.id == request.id }))
        XCTAssertEqual(unchangedRequest.status, .pending)
        XCTAssertEqual(store.errorMessage, "当前状态不能执行这个操作。")
    }

    func testLoadIfNeededRepairsInvalidSelectedMemberID() async throws {
        var snapshot = DemoSeed.snapshot()
        snapshot.selectedMemberID = "missing-member"

        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        XCTAssertEqual(store.currentMember.id, try XCTUnwrap(snapshot.household.members.first).id)
    }

    func testAddRecipeRejectsUnauthorizedMember() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let member = try XCTUnwrap(store.household.members.first(where: { !$0.role.canEditRecipes }))
        store.switchMember(to: member)

        var draft = RecipeDraft()
        draft.title = "香煎豆腐"
        draft.ingredientText = "豆腐 1 块"
        draft.stepText = "煎熟后撒盐"

        let countBefore = store.household.recipes.count
        store.addRecipe(from: draft)

        XCTAssertEqual(store.household.recipes.count, countBefore)
        XCTAssertEqual(store.errorMessage, "当前身份无权新增菜谱。")
    }

    func testPersistFailureSetsErrorMessage() async throws {
        let repository = FailingKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let recipe = try XCTUnwrap(store.recipes.first)
        store.toggleFavorite(recipe: recipe)

        try await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertEqual(store.errorMessage, "保存失败，请稍后再试。")
    }
}

private actor TestKitchenRepository: KitchenRepository {
    private(set) var snapshot: HouseholdSnapshot
    private(set) var saveCallCount = 0

    init(snapshot: HouseholdSnapshot) {
        self.snapshot = snapshot
    }

    func load() async throws -> HouseholdSnapshot {
        snapshot
    }

    func save(_ snapshot: HouseholdSnapshot) async throws {
        self.snapshot = snapshot
        saveCallCount += 1
    }

    func latestSavedSnapshot() -> HouseholdSnapshot? {
        saveCallCount > 0 ? snapshot : nil
    }
}

private actor FailingKitchenRepository: KitchenRepository {
    let snapshot: HouseholdSnapshot

    init(snapshot: HouseholdSnapshot) {
        self.snapshot = snapshot
    }

    func load() async throws -> HouseholdSnapshot {
        snapshot
    }

    func save(_ snapshot: HouseholdSnapshot) async throws {
        throw TestRepositoryError.saveFailed
    }
}

private enum TestRepositoryError: Error {
    case saveFailed
}
