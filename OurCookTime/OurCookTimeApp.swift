import SwiftUI

@main
struct OurCookTimeApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.isLoaded {
                    RootView()
                        .environmentObject(store)
                        .alert("提示", isPresented: Binding(get: {
                            store.errorMessage != nil
                        }, set: { newValue in
                            if !newValue {
                                store.errorMessage = nil
                            }
                        })) {
                            Button("知道了", role: .cancel) {
                                store.errorMessage = nil
                            }
                        } message: {
                            Text(store.errorMessage ?? "")
                        }
                } else {
                    ZStack {
                        Color.kitchenBackground.ignoresSafeArea()
                        VStack(spacing: 16) {
                            Image(systemName: "fork.knife.circle.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(Color.kitchenAccent)
                            Text("正在准备家庭菜单")
                                .font(.system(.title3, design: .rounded).weight(.semibold))
                            Text("首次启动会加载一份演示家庭数据。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .task {
                        await store.loadIfNeeded()
                    }
                }
            }
        }
    }
}
