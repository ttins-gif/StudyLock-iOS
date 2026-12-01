import Foundation
import ActivityKit

/// Live Activity attributes for Lock Screen & Dynamic Island display.
struct StudyActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Today's date label, e.g. "Thứ 3, 01/12"
        var dateLabel: String
        /// Exam happening today (if any) - always highlighted on Lock Screen!
        var todayExamTitle: String?
        var todayExamTime: String?
        var todayExamRoom: String?
        /// Compact list of today's classes to display on Lock Screen pop-up
        var todayClasses: [CompactClassItem]
        /// Next upcoming deadline title (optional)
        var nextDeadlineTitle: String?
        var nextDeadlineTime: String?
    }

    struct CompactClassItem: Codable, Hashable, Identifiable {
        var id: String
        var subject: String
        var timeRange: String
        var room: String
        var isOngoing: Bool
        var isFinished: Bool
    }

    var title: String
}
