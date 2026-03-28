import XCTest
@testable import OurCookTime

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
        let savedSelectedMemberID = try await waitForSavedSnapshot(in: repository).selectedMemberID
        XCTAssertEqual(savedSelectedMemberID, cook?.id)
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
        let savedSnapshot = try await waitForSavedSnapshot(in: repository)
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
        let saveCallCount = try await waitForSaveCallCount(in: repository, expectedMinimum: 1)
        XCTAssertEqual(saveCallCount, 1)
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

    func testLoadIfNeededFallsBackToDemoWhenRepositoryLoadFails() async throws {
        let store = AppStore(repository: FailingLoadKitchenRepository())

        await store.loadIfNeeded()

        XCTAssertTrue(store.isLoaded)
        XCTAssertEqual(store.errorMessage, "加载本地数据失败，已回退到演示数据。")
        XCTAssertEqual(store.household.members.count, DemoSeed.snapshot().household.members.count)
        XCTAssertEqual(store.household.recipes.count, DemoSeed.snapshot().household.recipes.count)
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

    func testMyRequestsOnlyIncludesCurrentMemberAndSortsByCreatedAtDescending() async throws {
        let now = Date(timeIntervalSince1970: 1_715_500_000)
        var snapshot = DemoSeed.snapshot(now: now)
        snapshot.selectedMemberID = "member_me"
        snapshot.household.requests = [
            MealRequest(
                id: "my_older",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_me",
                assignedCookID: nil,
                note: "旧请求",
                desiredAt: now.addingTimeInterval(3600),
                status: .pending,
                createdAt: now.addingTimeInterval(-300),
                updatedAt: now.addingTimeInterval(-300)
            ),
            MealRequest(
                id: "other_newest",
                recipeID: "recipe_ribs",
                requestedByID: "member_dad",
                assignedCookID: nil,
                note: "别人的请求",
                desiredAt: now.addingTimeInterval(7200),
                status: .pending,
                createdAt: now.addingTimeInterval(-100),
                updatedAt: now.addingTimeInterval(-100)
            ),
            MealRequest(
                id: "my_newest",
                recipeID: "recipe_beef_noodle",
                requestedByID: "member_me",
                assignedCookID: nil,
                note: "新请求",
                desiredAt: nil,
                status: .pending,
                createdAt: now,
                updatedAt: now
            )
        ]

        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)
        await store.loadIfNeeded()

        XCTAssertEqual(store.myRequests.map(\.id), ["my_newest", "my_older"])
        XCTAssertTrue(store.myRequests.allSatisfy { $0.requestedByID == store.currentMember.id })
    }

    func testKitchenBoardRequestsSortsActiveFirstThenDesiredAtWithNilAtEnd() async throws {
        let now = Date(timeIntervalSince1970: 1_715_700_000)
        let activeEarly = MealRequest(
            id: "active_early",
            recipeID: "recipe_tomato_egg",
            requestedByID: "member_dad",
            assignedCookID: nil,
            note: "",
            desiredAt: now.addingTimeInterval(300),
            status: .pending,
            createdAt: now,
            updatedAt: now
        )
        let activeLater = MealRequest(
            id: "active_later",
            recipeID: "recipe_ribs",
            requestedByID: "member_me",
            assignedCookID: "member_mom",
            note: "",
            desiredAt: now.addingTimeInterval(1200),
            status: .accepted,
            createdAt: now,
            updatedAt: now
        )
        let activeNoTime = MealRequest(
            id: "active_nil_time",
            recipeID: "recipe_beef_noodle",
            requestedByID: "member_me",
            assignedCookID: nil,
            note: "",
            desiredAt: nil,
            status: .snoozed,
            createdAt: now,
            updatedAt: now
        )
        let doneEarly = MealRequest(
            id: "done_early",
            recipeID: "recipe_chicken_soup",
            requestedByID: "member_dad",
            assignedCookID: "member_mom",
            note: "",
            desiredAt: now.addingTimeInterval(100),
            status: .completed,
            createdAt: now,
            updatedAt: now
        )
        let declinedNoTime = MealRequest(
            id: "declined_nil_time",
            recipeID: "recipe_pepper_pork",
            requestedByID: "member_me",
            assignedCookID: "member_mom",
            note: "",
            desiredAt: nil,
            status: .declined,
            createdAt: now,
            updatedAt: now
        )

        var snapshot = DemoSeed.snapshot(now: now)
        snapshot.household.requests = [declinedNoTime, activeNoTime, doneEarly, activeLater, activeEarly]

        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)
        await store.loadIfNeeded()

        XCTAssertEqual(
            store.kitchenBoardRequests.map(\.id),
            ["active_early", "active_later", "active_nil_time", "done_early", "declined_nil_time"]
        )
    }

    func testRequestStatsAndTopRecipeTitleUseRequestDistribution() async throws {
        let now = Date(timeIntervalSince1970: 1_716_000_000)
        var snapshot = DemoSeed.snapshot(now: now)
        snapshot.household.requests = [
            MealRequest(
                id: "r1",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_me",
                assignedCookID: nil,
                note: "",
                desiredAt: now,
                status: .pending,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "r2",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_dad",
                assignedCookID: "member_mom",
                note: "",
                desiredAt: now,
                status: .accepted,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "r3",
                recipeID: "recipe_ribs",
                requestedByID: "member_dad",
                assignedCookID: "member_mom",
                note: "",
                desiredAt: now,
                status: .completed,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "r4",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_me",
                assignedCookID: "member_mom",
                note: "",
                desiredAt: nil,
                status: .declined,
                createdAt: now,
                updatedAt: now
            )
        ]

        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)
        await store.loadIfNeeded()

        XCTAssertEqual(store.activeRequestCount, 2)
        XCTAssertEqual(store.completedRequestCount, 1)
        XCTAssertEqual(store.topRecipeTitle, "番茄炒蛋")
    }

    func testMemberNameReturnsUnspecifiedForUnknownOrMissingID() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        XCTAssertEqual(store.memberName(for: nil), "未指定")
        XCTAssertEqual(store.memberName(for: "missing_member"), "未指定")
    }

    func testLoadIfNeededNormalizesInvalidFavoritesAndAssigneeReferences() async throws {
        let now = Date(timeIntervalSince1970: 1_716_300_000)
        var snapshot = DemoSeed.snapshot(now: now)
        snapshot.household.members[0].favoriteRecipeIDs = ["recipe_ribs", "missing_recipe"]
        snapshot.household.requests = [
            MealRequest(
                id: "valid_request_bad_assignee",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_dad",
                assignedCookID: "ghost_cook",
                note: "",
                desiredAt: now,
                status: .accepted,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "invalid_recipe_request",
                recipeID: "ghost_recipe",
                requestedByID: "member_dad",
                assignedCookID: nil,
                note: "",
                desiredAt: now,
                status: .pending,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "invalid_requester_request",
                recipeID: "recipe_ribs",
                requestedByID: "ghost_member",
                assignedCookID: nil,
                note: "",
                desiredAt: now,
                status: .pending,
                createdAt: now,
                updatedAt: now
            )
        ]

        let repository = TestKitchenRepository(snapshot: snapshot)
        let store = AppStore(repository: repository)

        await store.loadIfNeeded()

        let mom = try XCTUnwrap(store.household.members.first(where: { $0.id == "member_mom" }))
        XCTAssertEqual(mom.favoriteRecipeIDs, ["recipe_ribs"])
        XCTAssertEqual(store.household.requests.map(\.id), ["valid_request_bad_assignee"])
        let normalizedRequest = try XCTUnwrap(store.household.requests.first)
        XCTAssertNil(normalizedRequest.assignedCookID)
        XCTAssertEqual(store.memberName(for: normalizedRequest.assignedCookID), "未指定")
    }

    func testCreateMealRequestWithNilDesiredAtRemainsNilAcrossCollections() async throws {
        let repository = TestKitchenRepository(snapshot: DemoSeed.snapshot())
        let store = AppStore(repository: repository)
        await store.loadIfNeeded()

        let recipe = try XCTUnwrap(store.recipes.first)
        let note = "nil desired time"
        store.createMealRequest(for: recipe, note: note, desiredAt: nil)

        let createdInMyRequests = try XCTUnwrap(
            store.myRequests.first(where: { $0.note == note && $0.recipeID == recipe.id })
        )
        let createdInKitchenBoard = try XCTUnwrap(
            store.kitchenBoardRequests.first(where: { $0.id == createdInMyRequests.id })
        )

        XCTAssertNil(createdInMyRequests.desiredAt)
        XCTAssertNil(createdInKitchenBoard.desiredAt)
    }
}

@MainActor
final class LocalJSONKitchenRepositoryTests: XCTestCase {
    func testLoadSeedsDemoSnapshotWhenStorageIsMissing() async throws {
        let backup = try captureLocalRepositoryFileState()
        defer { restoreLocalRepositoryFileState(backup) }

        if FileManager.default.fileExists(atPath: backup.url.path) {
            try FileManager.default.removeItem(at: backup.url)
        }

        let repository = LocalJSONKitchenRepository()
        let firstLoad = try await repository.load()
        let secondLoad = try await repository.load()

        XCTAssertFalse(firstLoad.household.members.isEmpty)
        XCTAssertFalse(firstLoad.household.recipes.isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: backup.url.path))
        XCTAssertEqual(secondLoad.selectedMemberID, firstLoad.selectedMemberID)
        XCTAssertEqual(secondLoad.household.members.map(\.id), firstLoad.household.members.map(\.id))
        XCTAssertEqual(secondLoad.household.recipes.map(\.id), firstLoad.household.recipes.map(\.id))
        XCTAssertEqual(secondLoad.household.requests.map(\.id), firstLoad.household.requests.map(\.id))
    }

    func testSaveAndLoadRoundTripsSnapshotIncludingNilDesiredTime() async throws {
        let backup = try captureLocalRepositoryFileState()
        defer { restoreLocalRepositoryFileState(backup) }

        let now = Date(timeIntervalSince1970: 1_716_500_000)
        var snapshot = DemoSeed.snapshot(now: now)
        snapshot.selectedMemberID = "member_dad"
        snapshot.household.requests = [
            MealRequest(
                id: "roundtrip_nil_desired",
                recipeID: "recipe_tomato_egg",
                requestedByID: "member_me",
                assignedCookID: nil,
                note: "no desired time",
                desiredAt: nil,
                status: .pending,
                createdAt: now,
                updatedAt: now
            ),
            MealRequest(
                id: "roundtrip_assigned",
                recipeID: "recipe_ribs",
                requestedByID: "member_dad",
                assignedCookID: "member_mom",
                note: "assigned",
                desiredAt: now.addingTimeInterval(600),
                status: .accepted,
                createdAt: now,
                updatedAt: now
            )
        ]

        let repository = LocalJSONKitchenRepository()
        try await repository.save(snapshot)
        let loaded = try await repository.load()

        XCTAssertEqual(loaded, snapshot)
        XCTAssertNil(loaded.household.requests.first(where: { $0.id == "roundtrip_nil_desired" })?.desiredAt)
    }

    func testSaveOverridesPreviousSnapshot() async throws {
        let backup = try captureLocalRepositoryFileState()
        defer { restoreLocalRepositoryFileState(backup) }

        let now = Date(timeIntervalSince1970: 1_716_800_000)
        var first = DemoSeed.snapshot(now: now)
        first.household.name = "First Snapshot"

        var second = DemoSeed.snapshot(now: now.addingTimeInterval(1_000))
        second.household.name = "Second Snapshot"
        second.household.requests.removeAll()
        second.selectedMemberID = "member_mom"

        let repository = LocalJSONKitchenRepository()
        try await repository.save(first)
        try await repository.save(second)

        let loaded = try await repository.load()
        XCTAssertEqual(loaded.household.name, "Second Snapshot")
        XCTAssertEqual(loaded.selectedMemberID, "member_mom")
        XCTAssertTrue(loaded.household.requests.isEmpty)
    }

    func testLoadThrowsWhenStoredJSONIsCorrupted() async throws {
        let backup = try captureLocalRepositoryFileState()
        defer { restoreLocalRepositoryFileState(backup) }

        try Data("not valid json".utf8).write(to: backup.url, options: .atomic)

        let repository = LocalJSONKitchenRepository()
        do {
            _ = try await repository.load()
            XCTFail("Expected load() to throw when stored JSON is corrupted.")
        } catch {
            XCTAssertTrue(error is DecodingError)
        }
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

private actor FailingLoadKitchenRepository: KitchenRepository {
    func load() async throws -> HouseholdSnapshot {
        throw TestRepositoryError.loadFailed
    }

    func save(_ snapshot: HouseholdSnapshot) async throws {}
}

private enum TestRepositoryError: Error {
    case saveFailed
    case loadFailed
}

private struct LocalRepositoryFileState {
    let url: URL
    let existed: Bool
    let data: Data?
}

private func captureLocalRepositoryFileState() throws -> LocalRepositoryFileState {
    let url = try localRepositoryStorageURL()
    let existed = FileManager.default.fileExists(atPath: url.path)
    let data = existed ? try Data(contentsOf: url) : nil
    return LocalRepositoryFileState(url: url, existed: existed, data: data)
}

private func restoreLocalRepositoryFileState(_ state: LocalRepositoryFileState) {
    do {
        try FileManager.default.createDirectory(
            at: state.url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        if state.existed, let data = state.data {
            try data.write(to: state.url, options: .atomic)
            return
        }

        if FileManager.default.fileExists(atPath: state.url.path) {
            try FileManager.default.removeItem(at: state.url)
        }
    } catch {
        assertionFailure("Failed to restore local repository file state: \(error)")
    }
}

private func localRepositoryStorageURL() throws -> URL {
    let supportURL = try FileManager.default.url(
        for: .applicationSupportDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true
    )
    let folderURL = supportURL.appendingPathComponent("OurCookTime", isDirectory: true)
    try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
    return folderURL.appendingPathComponent("household.json")
}

private func waitForSavedSnapshot(
    in repository: TestKitchenRepository,
    timeoutNanoseconds: UInt64 = 200_000_000
) async throws -> HouseholdSnapshot {
    let deadline = ContinuousClock.now + .nanoseconds(Int(timeoutNanoseconds))
    while ContinuousClock.now < deadline {
        if let snapshot = await repository.latestSavedSnapshot() {
            return snapshot
        }
        try await Task.sleep(nanoseconds: 10_000_000)
    }

    XCTFail("Timed out waiting for repository to persist a snapshot.")
    throw TestWaitError.timedOut
}

private func waitForSaveCallCount(
    in repository: TestKitchenRepository,
    expectedMinimum: Int,
    timeoutNanoseconds: UInt64 = 200_000_000
) async throws -> Int {
    let deadline = ContinuousClock.now + .nanoseconds(Int(timeoutNanoseconds))
    while ContinuousClock.now < deadline {
        let count = await repository.saveCallCount
        if count >= expectedMinimum {
            return count
        }
        try await Task.sleep(nanoseconds: 10_000_000)
    }

    XCTFail("Timed out waiting for repository save count to reach \(expectedMinimum).")
    throw TestWaitError.timedOut
}

private enum TestWaitError: Error {
    case timedOut
}
