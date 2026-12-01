import SwiftUI

@main
struct StudyLockApp: App {
    @StateObject private var store = ScheduleStore.shared
    @StateObject private var notifications = NotificationManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView {
                TodayView()
                    .tabItem {
                        Label("Hôm nay", systemImage: "calendar.badge.clock")
                    }

                TimetableView()
                    .tabItem {
                        Label("Lịch học", systemImage: "book.closed")
                    }

                ExamsView()
                    .tabItem {
                        Label("Lịch thi", systemImage: "exclamationmark.triangle.fill")
                    }

                DeadlinesView()
                    .tabItem {
                        Label("Deadline", systemImage: "bell.badge.fill")
                    }
            }
            .environmentObject(store)
            .environmentObject(notifications)
            .task {
                await notifications.requestPermission()
                await store.syncFromGitHub()
                await notifications.rescheduleAll(store: store)
                if #available(iOS 16.2, *) {
                    _ = await store.startOrUpdateLiveActivity()
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task {
                        if #available(iOS 16.2, *) {
                            _ = await store.startOrUpdateLiveActivity()
                        }
                    }
                }
            }
        }
    }
}
