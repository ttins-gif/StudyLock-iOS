import Foundation
import UserNotifications

@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false

    func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
        } catch {
            isAuthorized = false
        }
    }

    func rescheduleAll(store: ScheduleStore) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        // 1. Schedule Deadline reminders (24h, 3h, and 30m before due date)
        for dl in store.activeDeadlines {
            guard let due = dl.parsedDueDate, due > Date() else { continue }
            let offsets: [(TimeInterval, String)] = [
                (-24 * 3600, "Còn 24 giờ"),
                (-3 * 3600, "Còn 3 giờ"),
                (-30 * 60, "Còn 30 phút")
            ]
            for (offset, label) in offsets {
                let fireDate = due.addingTimeInterval(offset)
                guard fireDate > Date() else { continue }
                let content = UNMutableNotificationContent()
                content.title = "⏰ Deadline (\(label)): \(dl.title)"
                content.body = "\(dl.course) — Hạn chót: \(dl.displayDueDate)"
                content.sound = .default

                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(
                    identifier: "dl-\(dl.id)-\(Int(abs(offset)))",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(req)
            }
        }

        // 2. Schedule Exam reminders (1 day before at 20:00 + 1 hour before exam)
        for exam in store.activeExams() {
            guard let examStart = exam.fullStartDate, examStart > Date() else { continue }

            // 1 hour before exam
            let oneHourBefore = examStart.addingTimeInterval(-3600)
            if oneHourBefore > Date() {
                let content = UNMutableNotificationContent()
                content.title = "🚨 Sắp thi: \(exam.subject)"
                content.body = "Giờ thi: \(exam.startTime) • Phòng: \(exam.room) \(exam.seat)"
                content.sound = .defaultCritical

                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: oneHourBefore)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "exam-1h-\(exam.id)", content: content, trigger: trigger)
                try? await center.add(req)
            }

            // Evening before exam at 20:00
            if let dayBefore = Calendar.current.date(byAdding: .day, value: -1, to: examStart),
               let eve = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: dayBefore),
               eve > Date() {
                let content = UNMutableNotificationContent()
                content.title = "📝 Ngày mai có lịch thi: \(exam.subject)"
                content.body = "Lúc \(exam.startTime) tại \(exam.room). Chuẩn bị thẻ SV và dụng cụ nhé!"
                content.sound = .default

                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: eve)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "exam-eve-\(exam.id)", content: content, trigger: trigger)
                try? await center.add(req)
            }
        }
    }
}
