import Foundation
import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
final class ScheduleStore: ObservableObject {
    static let shared = ScheduleStore()

    /// App Group ID shared between StudyLock App & StudyLockWidgets Extension
    static let appGroupID = "group.com.ttinsgif.studylock"
    static let storageKey = "studylock_payload_v1"
    static let githubURLKey = "studylock_github_raw_url"

    /// Default GitHub Raw URL so whenever the repo's data/schedule.json is updated,
    /// the iPhone app pulls the latest classes, exams, and deadlines automatically!
    static let defaultGitHubRawURL = "https://raw.githubusercontent.com/ttins-gif/StudyLock-iOS/main/data/schedule.json"

    @Published var classes: [ClassSession] = []
    @Published var exams: [ExamItem] = []
    @Published var deadlines: [DeadlineItem] = []
    @Published var lastSyncedAt: String = ""
    @Published var isSyncing: Bool = false
    @Published var syncMessage: String?
    @Published var githubRawURL: String {
        didSet {
            userDefaults.set(githubRawURL, forKey: Self.githubURLKey)
        }
    }

    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    init() {
        let savedURL = (UserDefaults(suiteName: Self.appGroupID) ?? .standard)
            .string(forKey: Self.githubURLKey)
        self.githubRawURL = savedURL?.isEmpty == false ? savedURL! : Self.defaultGitHubRawURL
        loadLocal()
    }

    // MARK: - Computed Filters

    /// Today's classes sorted by start time (respecting endDate)
    func todayClasses(reference: Date = Date()) -> [ClassSession] {
        let weekday = ClassSession.vietnameseWeekday(for: reference)
        return classes
            .filter { $0.weekday == weekday && $0.isActive(on: reference) }
            .sorted { $0.startMinutes < $1.startMinutes }
    }

    /// Exams happening TODAY (always pinned & highlighted)
    func todayExams(reference: Date = Date()) -> [ExamItem] {
        exams
            .filter { $0.isToday(reference: reference) }
            .sorted { $0.startTime < $1.startTime }
    }

    /// Active exams: today and future ONLY. Past exams are automatically hidden!
    func activeExams(reference: Date = Date()) -> [ExamItem] {
        exams
            .filter { !$0.isPastDay(reference: reference) }
            .sorted { ($0.parsedDate ?? .distantFuture) < ($1.parsedDate ?? .distantFuture) }
    }

    /// Upcoming incomplete deadlines sorted by due date
    var activeDeadlines: [DeadlineItem] {
        deadlines
            .filter { !$0.isCompleted }
            .sorted { ($0.parsedDueDate ?? .distantFuture) < ($1.parsedDueDate ?? .distantFuture) }
    }

    // MARK: - Persistence

    func loadLocal() {
        if let data = userDefaults.data(forKey: Self.storageKey),
           let payload = try? JSONDecoder().decode(SchedulePayload.self, from: data) {
            apply(payload: payload, save: false)
            return
        }

        // Fallback to bundled schedule.json
        if let bundleURL = Bundle.main.url(forResource: "schedule", withExtension: "json"),
           let data = try? Data(contentsOf: bundleURL),
           let payload = try? JSONDecoder().decode(SchedulePayload.self, from: data) {
            apply(payload: payload, save: true)
            return
        }
    }

    func saveLocal() {
        let payload = SchedulePayload(
            updatedAt: ISO8601DateFormatter().string(from: Date()),
            classes: classes,
            exams: exams,
            deadlines: deadlines
        )
        if let data = try? JSONEncoder().encode(payload) {
            userDefaults.set(data, forKey: Self.storageKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func apply(payload: SchedulePayload, save: Bool) {
        self.classes = payload.classes
        self.exams = payload.exams
        self.deadlines = payload.deadlines
        self.lastSyncedAt = payload.updatedAt
        if save {
            saveLocal()
        }
    }

    // MARK: - GitHub Raw Sync

    func syncFromGitHub() async {
        guard let url = URL(string: githubRawURL) else {
            syncMessage = "URL GitHub không hợp lệ"
            return
        }
        isSyncing = true
        syncMessage = nil
        defer { isSyncing = false }

        do {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                syncMessage = "Không tải được dữ liệu từ GitHub"
                return
            }
            let payload = try JSONDecoder().decode(SchedulePayload.self, from: data)
            apply(payload: payload, save: true)
            syncMessage = "Đã đồng bộ thành công từ GitHub"
        } catch {
            syncMessage = "Lỗi đồng bộ: \(error.localizedDescription)"
        }
    }

    // MARK: - CRUD Helpers

    func addClass(_ item: ClassSession) {
        classes.append(item)
        saveLocal()
    }

    func deleteClass(id: String) {
        classes.removeAll { $0.id == id }
        saveLocal()
    }

    func addExam(_ item: ExamItem) {
        exams.append(item)
        saveLocal()
    }

    func deleteExam(id: String) {
        exams.removeAll { $0.id == id }
        saveLocal()
    }

    func addDeadline(_ item: DeadlineItem) {
        deadlines.append(item)
        saveLocal()
    }

    func toggleDeadline(id: String) {
        if let idx = deadlines.firstIndex(where: { $0.id == id }) {
            deadlines[idx].isCompleted.toggle()
            saveLocal()
        }
    }

    func deleteDeadline(id: String) {
        deadlines.removeAll { $0.id == id }
        saveLocal()
    }

    // MARK: - Live Activity Content State Builder

    func buildLiveActivityState(reference: Date = Date()) -> StudyActivityAttributes.ContentState {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "EEEE, dd/MM"
        let dateLabel = df.string(from: reference).capitalized

        let examToday = todayExams(reference: reference).first
        let compactClasses = todayClasses(reference: reference).map { cls in
            let st = cls.status(at: reference)
            return StudyActivityAttributes.CompactClassItem(
                id: cls.id,
                subject: cls.subject,
                timeRange: "\(cls.startTime)-\(cls.endTime)",
                room: cls.room,
                isOngoing: st == .ongoing,
                isFinished: st == .finished
            )
        }

        let nextDL = activeDeadlines.first

        return StudyActivityAttributes.ContentState(
            dateLabel: dateLabel,
            todayExamTitle: examToday?.subject,
            todayExamTime: examToday.map { "\($0.startTime) - \($0.endTime)" },
            todayExamRoom: examToday?.room,
            todayClasses: compactClasses,
            nextDeadlineTitle: nextDL?.title,
            nextDeadlineTime: nextDL?.displayDueDate
        )
    }

    /// Starts or updates the Lock Screen Live Activity
    @available(iOS 16.2, *)
    func startOrUpdateLiveActivity() async -> String {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return "Vui lòng bật Live Activities trong Cài đặt iPhone."
        }

        let state = buildLiveActivityState()
        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 4, to: Date()))

        if let existing = Activity<StudyActivityAttributes>.activities.first {
            await existing.update(content)
            return "Đã cập nhật pop-up màn hình khóa!"
        } else {
            let attributes = StudyActivityAttributes(title: "StudyLock")
            do {
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
                return "Đã ghim lịch hôm nay lên màn hình khóa!"
            } catch {
                return "Không thể bật Live Activity: \(error.localizedDescription)"
            }
        }
    }

    @available(iOS 16.2, *)
    func stopLiveActivity() async {
        for activity in Activity<StudyActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
