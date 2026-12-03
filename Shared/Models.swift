import Foundation

// MARK: - Class Session (Lịch học)
struct ClassSession: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var subject: String
    var room: String
    var lecturer: String = ""
    /// 2 = Thứ 2, 3 = Thứ 3, ..., 7 = Thứ 7, 8 = Chủ Nhật
    var weekday: Int
    /// Format "HH:mm"
    var startTime: String
    /// Format "HH:mm"
    var endTime: String
    var period: String = ""
    /// Optional active date range ("yyyy-MM-dd")
    var startDate: String? = nil
    var endDate: String? = nil

    func isActive(on date: Date = Date()) -> Bool {
        let startOfRef = Calendar.current.startOfDay(for: date)
        if let startDate, let parsedStart = ExamItem.dateFormatter.date(from: startDate) {
            if startOfRef < Calendar.current.startOfDay(for: parsedStart) { return false }
        }
        if let endDate, let parsedEnd = ExamItem.dateFormatter.date(from: endDate) {
            if startOfRef > Calendar.current.startOfDay(for: parsedEnd) { return false }
        }
        return true
    }

    /// Converts iOS Calendar weekday (1 = Sunday, 2 = Monday ... 7 = Saturday)
    /// to Vietnamese weekday (2 = Thứ 2 ... 7 = Thứ 7, 8 = Chủ Nhật)
    static func vietnameseWeekday(for date: Date = Date()) -> Int {
        let calWeekday = Calendar.current.component(.weekday, from: date)
        return calWeekday == 1 ? 8 : calWeekday
    }

    static func weekdayLabel(_ weekday: Int) -> String {
        switch weekday {
        case 2: return "Thứ 2"
        case 3: return "Thứ 3"
        case 4: return "Thứ 4"
        case 5: return "Thứ 5"
        case 6: return "Thứ 6"
        case 7: return "Thứ 7"
        case 8: return "Chủ Nhật"
        default: return "Thứ \(weekday)"
        }
    }

    var startMinutes: Int {
        Self.minutes(from: startTime)
    }

    var endMinutes: Int {
        Self.minutes(from: endTime)
    }

    static func minutes(from hhmm: String) -> Int {
        let parts = hhmm.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return 0 }
        return parts[0] * 60 + parts[1]
    }

    enum SessionStatus: String {
        case ongoing = "Đang học"
        case upcoming = "Sắp tới"
        case finished = "Đã qua"
    }

    func status(at now: Date = Date()) -> SessionStatus {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: now)
        let nowMinutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        if nowMinutes >= startMinutes && nowMinutes <= endMinutes {
            return .ongoing
        } else if nowMinutes < startMinutes {
            return .upcoming
        } else {
            return .finished
        }
    }
}

// MARK: - Exam Item (Lịch thi)
struct ExamItem: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var subject: String
    /// Format "yyyy-MM-dd"
    var date: String
    /// Format "HH:mm"
    var startTime: String
    /// Format "HH:mm"
    var endTime: String
    var room: String
    var seat: String = ""
    var note: String = ""

    static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone.current
        return df
    }()

    static let displayDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "dd/MM/yyyy"
        df.locale = Locale(identifier: "vi_VN")
        return df
    }()

    var parsedDate: Date? {
        Self.dateFormatter.date(from: date)
    }

    var displayDate: String {
        guard let d = parsedDate else { return date }
        return Self.displayDateFormatter.string(from: d)
    }

    /// True if exam is today
    func isToday(reference: Date = Date()) -> Bool {
        guard let d = parsedDate else { return false }
        return Calendar.current.isDate(d, inSameDayAs: reference)
    }

    /// True if exam date is strictly before today (qua ngày thì bỏ qua không hiện lại nữa)
    func isPastDay(reference: Date = Date()) -> Bool {
        guard let d = parsedDate else { return false }
        let startOfToday = Calendar.current.startOfDay(for: reference)
        return d < startOfToday
    }

    /// Days remaining from today (0 = today, 1 = tomorrow, etc.)
    func daysUntil(reference: Date = Date()) -> Int? {
        guard let d = parsedDate else { return nil }
        let startOfToday = Calendar.current.startOfDay(for: reference)
        let startOfExam = Calendar.current.startOfDay(for: d)
        return Calendar.current.dateComponents([.day], from: startOfToday, to: startOfExam).day
    }

    var fullStartDate: Date? {
        guard let d = parsedDate else { return nil }
        let parts = startTime.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return d }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: d)
    }
}

// MARK: - Deadline Item (Nhắc nhở Deadline)
enum DeadlinePriority: String, Codable, CaseIterable, Identifiable {
    case high
    case medium
    case low

    var id: String { rawValue }

    var label: String {
        switch self {
        case .high: return "Gấp"
        case .medium: return "Trung bình"
        case .low: return "Thấp"
        }
    }
}

struct DeadlineItem: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var title: String
    var course: String
    /// ISO8601 date string
    var dueDate: String
    var priority: DeadlinePriority = .medium
    var isCompleted: Bool = false
    var notes: String = ""

    static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static let displayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm - dd/MM/yyyy"
        df.locale = Locale(identifier: "vi_VN")
        return df
    }()

    var parsedDueDate: Date? {
        if let d = Self.isoFormatter.date(from: dueDate) {
            return d
        }
        let fallback = ISO8601DateFormatter()
        fallback.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fallback.date(from: dueDate)
    }

    var displayDueDate: String {
        guard let d = parsedDueDate else { return dueDate }
        return Self.displayFormatter.string(from: d)
    }

    var isOverdue: Bool {
        guard let d = parsedDueDate, !isCompleted else { return false }
        return d < Date()
    }
}

// MARK: - Root JSON Payload (Synced with GitHub)
struct SchedulePayload: Codable {
    var updatedAt: String
    var classes: [ClassSession]
    var exams: [ExamItem]
    var deadlines: [DeadlineItem]
}
