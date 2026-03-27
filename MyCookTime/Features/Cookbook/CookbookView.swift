import SwiftUI

struct CookbookView: View {
    @EnvironmentObject private var store: AppStore
    @State private var searchText = ""
    @State private var selectedCategory: RecipeCategory?
    @State private var showingEditor = false
    
    private var filterSummaryText: String {
        if filteredRecipes.isEmpty {
            return "当前筛选下暂无结果"
        }
        if let selectedCategory {
            return "当前筛选：\(selectedCategory.title) · 共 \(filteredRecipes.count) 道"
        }
        return "当前筛选：全部 · 共 \(filteredRecipes.count) 道"
    }

    private var filteredRecipes: [Recipe] {
        store.recipes.filter { recipe in
            let matchesSearch = searchText.isEmpty ||
            recipe.title.localizedCaseInsensitiveContains(searchText) ||
            recipe.tags.contains(where: { $0.localizedCaseInsensitiveContains(searchText) })

            let matchesCategory = selectedCategory.map { recipe.categories.contains($0) } ?? true
            return matchesSearch && matchesCategory
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerNotice
                    filterSection
                    Text(filterSummaryText)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)

                    if filteredRecipes.isEmpty {
                        emptyState
                    } else {
                        ForEach(filteredRecipes, id: \.id) { recipe in
                            NavigationLink {
                                RecipeDetailView(recipe: recipe)
                            } label: {
                                KitchenCard {
                                    HStack(spacing: 16) {
                                        RecipeArt(symbol: recipe.coverSymbol, compact: true)
                                            .frame(width: 92)
                                        VStack(alignment: .leading, spacing: 8) {
                                            HStack {
                                                Text(recipe.title)
                                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                                    .foregroundStyle(.primary)
                                                Spacer()
                                                if store.isFavorite(recipe) {
                                                    Image(systemName: "heart.fill")
                                                        .foregroundStyle(Color.kitchenAccent)
                                                }
                                            }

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
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.kitchenBackground.ignoresSafeArea())
            .navigationTitle("家庭菜单")
            .searchable(text: $searchText, prompt: "搜索菜名或标签")
            .toolbar {
                if store.canCurrentMemberEditRecipes {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingEditor = true
                        } label: {
                            Label("新增菜谱", systemImage: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingEditor) {
                RecipeEditorView()
            }
        }
    }

    private var headerNotice: some View {
        KitchenCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(store.canCurrentMemberEditRecipes ? "当前是做饭成员视角" : "当前是家庭成员视角")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                Text(store.canCurrentMemberEditRecipes ? "这里既是家庭菜单，也是新增常做菜的入口。" : "当前身份不能新增菜谱，你可以在这里找菜并发起点菜请求。")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
                
                if store.canCurrentMemberEditRecipes {
                    Button {
                        showingEditor = true
                    } label: {
                        Label("新增家里常做菜", systemImage: "plus")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(Color.kitchenAccent)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        store.selectedTab = .requests
                    } label: {
                        Label("查看我的点菜状态", systemImage: "arrow.right")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(Color.kitchenAccent)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if store.recipes.isEmpty {
            EmptyStateCard(
                title: "家庭菜单还是空的",
                message: store.canCurrentMemberEditRecipes ? "先新增几道家里常做的菜，其他成员才能开始浏览和点菜。" : "现在还没有可浏览的菜谱，等做饭成员先补几道常做菜后再来看看。",
                actionTitle: store.canCurrentMemberEditRecipes ? "新增菜谱" : nil,
                systemImage: "book.closed"
            ) {
                showingEditor = true
            }
        } else {
            EmptyStateCard(
                title: "没有找到匹配的菜",
                message: "试试清空搜索词或切换分类，看看家庭菜单里的其他菜。",
                actionTitle: "清空筛选",
                systemImage: "magnifyingglass"
            ) {
                searchText = ""
                selectedCategory = nil
            }
        }
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                filterChip(title: "全部", active: selectedCategory == nil) {
                    selectedCategory = nil
                }

                ForEach(RecipeCategory.allCases, id: \.id) { category in
                    filterChip(title: category.title, active: selectedCategory == category) {
                        selectedCategory = category
                    }
                }
            }
        }
    }
    
    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("筛选菜谱", subtitle: "先按分类和关键词缩小范围，再决定今天想吃什么")
            filters
        }
    }

    private func filterChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(active ? Color.kitchenAccentLight : Color.kitchenSurface)
                )
                .foregroundStyle(active ? Color.kitchenAccent : Color.primary)
        }
        .buttonStyle(.plain)
    }
}

struct RecipeDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let recipe: Recipe
    @State private var showingComposer = false
    @State private var favoriteToast: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                RecipeArt(symbol: recipe.coverSymbol)

                VStack(alignment: .leading, spacing: 10) {
                    Text(recipe.title)
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    Text(recipe.summary)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 10) {
                        TagChip(title: "\(recipe.prepMinutes) 分钟")
                        ForEach(recipe.categories, id: \.id) { category in
                            TagChip(title: category.title)
                        }
                    }
                }

                if !recipe.tags.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader("口味标签")
                        FlowLayout(items: recipe.tags)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader("需要准备")
                    ForEach(recipe.ingredientLines, id: \.self) { line in
                        Label(line, systemImage: "checkmark.circle.fill")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(Color.primary, Color.kitchenAccent)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader("做法步骤")
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(Color.kitchenAccentLight))
                                .foregroundStyle(Color.kitchenAccent)
                            Text(step)
                                .font(.system(.body, design: .rounded))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 100)
        }
        .background(Color.kitchenBackground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if store.toggleFavorite(recipe: recipe) {
                        favoriteToast = store.isFavorite(recipe) ? "已加入收藏" : "已取消收藏"
                    }
                } label: {
                    Image(systemName: store.isFavorite(recipe) ? "heart.fill" : "heart")
                        .foregroundStyle(Color.kitchenAccent)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                Button("返回") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button {
                    showingComposer = true
                } label: {
                    Label("点这道菜", systemImage: "cart.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.kitchenAccent)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(.ultraThinMaterial)
        }
        .sheet(isPresented: $showingComposer) {
            MealRequestComposerView(recipe: recipe)
        }
        .overlay(alignment: .top) {
            if let favoriteToast {
                Text(favoriteToast)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 12)
            }
        }
        .onChange(of: favoriteToast) { _, newValue in
            guard newValue != nil else { return }
            Task {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                await MainActor.run {
                    favoriteToast = nil
                }
            }
        }
    }
}

struct MealRequestComposerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let recipe: Recipe
    private let unspecifiedDesiredTimeText = "未指定想吃时间，由做饭成员统一安排。"
    @State private var desiredAt = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var shouldSpecifyDesiredTime = false
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("点菜信息") {
                    Text(recipe.title)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                    Toggle("指定想吃时间", isOn: $shouldSpecifyDesiredTime)
                    if shouldSpecifyDesiredTime {
                        DatePicker("想吃时间", selection: $desiredAt, displayedComponents: [.date, .hourAndMinute])
                    } else {
                        Text(unspecifiedDesiredTimeText)
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    TextField("备注，例如少辣、多一点米饭", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("提交后会发生什么") {
                    Text(unspecifiedDesiredTimeText)
                    Text("做饭的人会在工作台看到这条请求，并可选择接单、稍后做或暂时不做。")
                    Text("当订单完成后，点菜的人可以在“点菜”页看到状态变更。")
                }
            }
            .navigationTitle("点这道菜")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("提交") {
                        let resolvedDesiredAt = shouldSpecifyDesiredTime ? desiredAt : nil
                        if store.createMealRequest(for: recipe, note: note, desiredAt: resolvedDesiredAt) {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct RecipeEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft = RecipeDraft()

    private let symbols = [
        "fork.knife.circle.fill",
        "flame.fill",
        "sun.max.fill",
        "leaf.fill",
        "takeoutbag.and.cup.and.straw.fill",
        "cup.and.saucer.fill",
        "fish.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("基础信息") {
                    TextField("菜名", text: $draft.title)
                    TextField("一句话说明这道菜", text: $draft.summary, axis: .vertical)
                        .lineLimit(2...4)
                    Stepper("制作时间 \(draft.prepMinutes) 分钟", value: $draft.prepMinutes, in: 5...180, step: 5)
                    Toggle("适合日常做", isOn: $draft.isEveryday)
                }

                Section("菜品风格") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(symbols, id: \.self) { symbol in
                                Button {
                                    draft.coverSymbol = symbol
                                } label: {
                                    RecipeArt(symbol: symbol, compact: true)
                                        .frame(width: 72)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                                .stroke(draft.coverSymbol == symbol ? Color.kitchenAccent : .clear, lineWidth: 2)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    ForEach(RecipeCategory.allCases, id: \.id) { category in
                        Button {
                            if draft.selectedCategories.contains(category) {
                                draft.selectedCategories.remove(category)
                            } else {
                                draft.selectedCategories.insert(category)
                            }
                        } label: {
                            HStack {
                                Text(category.title)
                                Spacer()
                                Image(systemName: draft.selectedCategories.contains(category) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(draft.selectedCategories.contains(category) ? Color.kitchenAccent : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section("食材和步骤") {
                    TextField("每行一个食材，例如：排骨 500g", text: $draft.ingredientText, axis: .vertical)
                        .lineLimit(5...8)
                    TextField("每行一个步骤", text: $draft.stepText, axis: .vertical)
                        .lineLimit(6...10)
                }

                Section("标签") {
                    TextField("用英文逗号分隔，例如：快手,微辣,适合晚餐", text: $draft.tagsText)
                }

                if !draft.canSave {
                    Section("保存前还需要") {
                        if draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("补上菜名")
                        }
                        if draft.ingredientLines.isEmpty {
                            Text("至少填写一行食材")
                        }
                        if draft.steps.isEmpty {
                            Text("至少填写一个步骤")
                        }
                    }
                }
            }
            .navigationTitle("新增菜谱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        if store.addRecipe(from: draft) {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(!draft.canSave)
                }
            }
        }
    }
}

struct FlowLayout: View {
    let items: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                TagChip(title: item)
            }
        }
    }
}
