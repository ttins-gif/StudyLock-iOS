import WidgetKit
import SwiftUI

struct StudyLockEntry: TimelineEntry {
    let date: Date
    let todayClasses: [ClassSession]
    let todayExams: [ExamItem]
    let nextDeadline: DeadlineItem?
}

struct StudyLockProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyLockEntry {
        StudyLockEntry(date: Date(), todayClasses: [], todayExams: [], nextDeadline: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyLockEntry) -> Void) {
        completion(loadEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyLockEntry>) -> Void) {
        let now = Date()
        let entry = loadEntry(for: now)
        // Refresh every 30 minutes & at midnight so past exams disappear automatically
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry(for date: Date) -> StudyLockEntry {
        let defaults = UserDefaults(suiteName: ScheduleStore.appGroupID) ?? .standard
        guard let data = defaults.data(forKey: ScheduleStore.storageKey),
              let payload = try? JSONDecoder().decode(SchedulePayload.self, from: data) else {
            return StudyLockEntry(date: date, todayClasses: [], todayExams: [], nextDeadline: nil)
        }

        let weekday = ClassSession.vietnameseWeekday(for: date)
        let classesToday = payload.classes
            .filter { $0.weekday == weekday && $0.isActive(on: date) }
            .sorted { $0.startMinutes < $1.startMinutes }

        let examsToday = payload.exams
            .filter { $0.isToday(reference: date) }
            .sorted { $0.startTime < $1.startTime }

        let nextDL = payload.deadlines
            .filter { !$0.isCompleted }
            .sorted { ($0.parsedDueDate ?? .distantFuture) < ($1.parsedDueDate ?? .distantFuture) }
            .first

        return StudyLockEntry(
            date: date,
            todayClasses: classesToday,
            todayExams: examsToday,
            nextDeadline: nextDL
        )
    }
}

struct StudyLockWidgetEntryView: View {
    var entry: StudyLockProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                if let exam = entry.todayExams.first {
                    Text("🚨 THI: \(exam.subject)")
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text("\(exam.startTime) • \(exam.room)")
                        .font(.caption2)
                } else if let firstClass = entry.todayClasses.first(where: { $0.status(at: entry.date) != .finished }) ?? entry.todayClasses.first {
                    Text("📚 \(firstClass.subject)")
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text("\(firstClass.startTime)-\(firstClass.endTime) • \(firstClass.room)")
                        .font(.caption2)
                        .lineLimit(1)
                    if entry.todayClasses.count > 1 {
                        Text("+\(entry.todayClasses.count - 1) tiết khác hôm nay")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("StudyLock")
                        .font(.caption.bold())
                    Text("Hôm nay không có tiết học")
                        .font(.caption2)
                }
            }
            .containerBackground(.clear, for: .widget)

        case .accessoryInline:
            if let exam = entry.todayExams.first {
                Text("🚨 THI \(exam.startTime): \(exam.subject)")
            } else if let first = entry.todayClasses.first(where: { $0.status(at: entry.date) != .finished }) {
                Text("📚 \(first.startTime) \(first.subject)")
            } else {
                Text("Hôm nay không có tiết")
            }

        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    if !entry.todayExams.isEmpty {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                        Text("THI")
                            .font(.caption2.bold())
                    } else {
                        Text("\(entry.todayClasses.count)")
                            .font(.title3.bold())
                        Text("tiết")
                            .font(.caption2)
                    }
                }
            }
            .containerBackground(.clear, for: .widget)

        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Hôm nay")
                        .font(.headline)
                    Spacer()
                    if !entry.todayExams.isEmpty {
                        Text("CÓ THI")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                if let exam = entry.todayExams.first {
                    Text("🚨 \(exam.subject) (\(exam.startTime))")
                        .font(.caption.bold())
                        .foregroundStyle(.red)
                        .lineLimit(1)
                }
                ForEach(entry.todayClasses.prefix(3)) { cls in
                    Text("\(cls.startTime) • \(cls.subject)")
                        .font(.caption)
                        .lineLimit(1)
                }
                if entry.todayClasses.isEmpty {
                    Text("Không có tiết học")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

struct StudyLockWidget: Widget {
    let kind: String = "StudyLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StudyLockProvider()) { entry in
            StudyLockWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Lịch học & Lịch thi")
        .description("Hiển thị tiết học hôm nay và cảnh báo lịch thi ngay trên màn hình khóa.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
            .systemSmall,
            .systemMedium
        ])
    }
}
