import Foundation

protocol KitchenRepository: Sendable {
    func load() async throws -> HouseholdSnapshot
    func save(_ snapshot: HouseholdSnapshot) async throws
}

enum DemoSeed {
    static func snapshot(now: Date = Date()) -> HouseholdSnapshot {
        let mom = FamilyMember(
            id: "member_mom",
            name: "妈妈",
            role: .cook,
            avatarSymbol: "heart.circle.fill",
            favoriteRecipeIDs: ["recipe_ribs", "recipe_chicken_soup"]
        )

        let dad = FamilyMember(
            id: "member_dad",
            name: "爸爸",
            role: .member,
            avatarSymbol: "leaf.circle.fill",
            favoriteRecipeIDs: ["recipe_pepper_pork"]
        )

        let me = FamilyMember(
            id: "member_me",
            name: "我",
            role: .member,
            avatarSymbol: "star.circle.fill",
            favoriteRecipeIDs: ["recipe_tomato_egg", "recipe_beef_noodle"]
        )

        let recipes = [
            Recipe(
                id: "recipe_ribs",
                title: "红烧排骨",
                summary: "适合周末做的大菜，味道浓郁，很下饭。",
                coverSymbol: "flame.fill",
                categories: [.braised, .homeStyle, .comfortFood],
                ingredientLines: ["排骨 500g", "生抽 2 勺", "老抽 1 勺", "冰糖 10 粒", "姜片 4 片"],
                steps: ["排骨焯水后沥干。", "锅里少油，炒糖色，下排骨和姜片翻炒。", "加入生抽、老抽和热水，小火焖 35 分钟。", "大火收汁，出锅前撒葱花。"],
                prepMinutes: 50,
                tags: ["偏甜口", "下饭", "招牌菜"],
                isEveryday: false,
                createdByMemberID: mom.id,
                lastCookedAt: Calendar.current.date(byAdding: .day, value: -3, to: now)
            ),
            Recipe(
                id: "recipe_tomato_egg",
                title: "番茄炒蛋",
                summary: "最稳定的家常菜，十几分钟就能完成。",
                coverSymbol: "sun.max.fill",
                categories: [.homeStyle, .quick],
                ingredientLines: ["番茄 2 个", "鸡蛋 3 个", "盐 适量", "糖 少许", "葱花 少许"],
                steps: ["鸡蛋打散炒熟后盛出。", "番茄切块下锅，炒出汁水。", "加入鸡蛋翻炒，调入盐和少许糖。", "出锅前撒葱花。"],
                prepMinutes: 15,
                tags: ["快手", "清爽", "常做"],
                isEveryday: true,
                createdByMemberID: mom.id,
                lastCookedAt: Calendar.current.date(byAdding: .day, value: -1, to: now)
            ),
            Recipe(
                id: "recipe_pepper_pork",
                title: "青椒肉丝",
                summary: "工作日非常适合的一道快炒菜，配米饭很稳。",
                coverSymbol: "leaf.fill",
                categories: [.homeStyle, .quick],
                ingredientLines: ["里脊肉 250g", "青椒 2 个", "料酒 1 勺", "生抽 1 勺", "淀粉 少许"],
                steps: ["肉丝提前用料酒、生抽、淀粉抓匀。", "青椒切丝备用。", "先炒肉丝至变色，再下青椒翻炒。", "加盐调味后即可出锅。"],
                prepMinutes: 18,
                tags: ["微辣", "工作日晚餐"],
                isEveryday: true,
                createdByMemberID: mom.id,
                lastCookedAt: Calendar.current.date(byAdding: .day, value: -5, to: now)
            ),
            Recipe(
                id: "recipe_beef_noodle",
                title: "牛肉面",
                summary: "一锅解决主食和荤菜，适合晚上想吃热乎的时候。",
                coverSymbol: "takeoutbag.and.cup.and.straw.fill",
                categories: [.noodles, .comfortFood],
                ingredientLines: ["牛腩 400g", "挂面 2 人份", "八角 2 个", "生抽 2 勺", "青菜 1 把"],
                steps: ["牛腩焯水后加香料炖 50 分钟。", "另起锅煮面和青菜。", "面捞出后浇牛肉汤和牛肉。", "按口味加香菜或辣椒。"],
                prepMinutes: 65,
                tags: ["一锅香", "面食", "周末"],
                isEveryday: false,
                createdByMemberID: mom.id,
                lastCookedAt: Calendar.current.date(byAdding: .day, value: -10, to: now)
            ),
            Recipe(
                id: "recipe_chicken_soup",
                title: "炖鸡汤",
                summary: "适合天气凉或者家里有人想喝汤的时候。",
                coverSymbol: "cup.and.saucer.fill",
                categories: [.soup, .comfortFood],
                ingredientLines: ["鸡半只", "香菇 6 朵", "姜片 5 片", "红枣 6 颗", "盐 适量"],
                steps: ["鸡块焯水后洗净。", "和香菇、红枣、姜片一起放入锅中。", "加足量热水，小火炖 60 分钟。", "出锅前加盐调味。"],
                prepMinutes: 75,
                tags: ["汤类", "温补", "周末"],
                isEveryday: false,
                createdByMemberID: mom.id,
                lastCookedAt: Calendar.current.date(byAdding: .day, value: -7, to: now)
            )
        ]

        let requests = [
            MealRequest(
                id: "request_pending",
                recipeID: "recipe_tomato_egg",
                requestedByID: dad.id,
                assignedCookID: nil,
                note: "今天晚上想吃，少放一点盐。",
                desiredAt: Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: now) ?? now,
                status: .pending,
                createdAt: Calendar.current.date(byAdding: .hour, value: -3, to: now) ?? now,
                updatedAt: Calendar.current.date(byAdding: .hour, value: -3, to: now) ?? now
            ),
            MealRequest(
                id: "request_cooking",
                recipeID: "recipe_beef_noodle",
                requestedByID: me.id,
                assignedCookID: mom.id,
                note: "多一点汤，晚上八点前吃。",
                desiredAt: Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: now) ?? now,
                status: .cooking,
                createdAt: Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now,
                updatedAt: Calendar.current.date(byAdding: .minute, value: -20, to: now) ?? now
            ),
            MealRequest(
                id: "request_completed",
                recipeID: "recipe_chicken_soup",
                requestedByID: dad.id,
                assignedCookID: mom.id,
                note: "想喝清淡一点的汤。",
                desiredAt: Calendar.current.date(byAdding: .day, value: -2, to: now) ?? now,
                status: .completed,
                createdAt: Calendar.current.date(byAdding: .day, value: -2, to: now) ?? now,
                updatedAt: Calendar.current.date(byAdding: .day, value: -2, to: now) ?? now
            )
        ]

        let household = Household(
            id: "household_demo",
            name: "家的小厨房",
            inviteCode: "FAMILY-2026",
            members: [mom, dad, me],
            recipes: recipes,
            requests: requests
        )

        return HouseholdSnapshot(household: household, selectedMemberID: me.id)
    }
}
