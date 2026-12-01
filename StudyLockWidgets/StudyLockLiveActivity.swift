import ActivityKit
import WidgetKit
import SwiftUI

@available(iOS 16.2, *)
struct StudyLockLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { context in
            // MARK: - Lock Screen Pop-up Banner
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(context.state.dateLabel, systemImage: "calendar.badge.clock")
                        .font(.caption.bold())
                        .foregroundStyle(.indigo)
                    Spacer()
                    Text("\(context.state.todayClasses.count) tiết hôm nay")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                }

                // Exam Today Highlight (Always pinned at top if today has an exam!)
                if let examTitle = context.state.todayExamTitle {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("THI HÔM NAY: \(examTitle)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text("\(context.state.todayExamTime ?? "") • \(context.state.todayExamRoom ?? "")")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                // Today's Classes List
                if context.state.todayClasses.isEmpty {
                    Text("Không có tiết học nào hôm nay")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(context.state.todayClasses.prefix(4)) { cls in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(cls.isOngoing ? Color.green : (cls.isFinished ? Color.gray : Color.indigo))
                                    .frame(width: 7, height: 7)
                                Text(cls.timeRange)
                                    .font(.caption2.monospacedDigit().bold())
                                    .foregroundStyle(cls.isFinished ? .secondary : .primary)
                                Text(cls.subject)
                                    .font(.caption.bold())
                                    .lineLimit(1)
                                    .foregroundStyle(cls.isFinished ? .secondary : .primary)
                                Spacer()
                                Text(cls.room)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }

                // Next Deadline footer
                if let dlTitle = context.state.nextDeadlineTitle {
                    HStack(spacing: 4) {
                        Image(systemName: "bell.badge.fill")
                            .foregroundStyle(.orange)
                        Text("Deadline: \(dlTitle) (\(context.state.nextDeadlineTime ?? ""))")
                            .lineLimit(1)
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .activityBackgroundTint(Color(.systemBackground).opacity(0.92))
            .activitySystemActionForegroundColor(.indigo)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.dateLabel, systemImage: "book.fill")
                        .font(.caption2.bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.todayExamTitle != nil {
                        Text("CÓ THI")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    } else {
                        Text("\(context.state.todayClasses.count) môn")
                            .font(.caption2.bold())
                            .foregroundStyle(.indigo)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let examTitle = context.state.todayExamTitle {
                            Text("🚨 THI: \(examTitle) (\(context.state.todayExamTime ?? ""))")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                                .lineLimit(1)
                        }
                        ForEach(context.state.todayClasses.prefix(3)) { cls in
                            HStack {
                                Text(cls.timeRange)
                                    .font(.caption2.monospacedDigit())
                                Text(cls.subject)
                                    .font(.caption2.bold())
                                    .lineLimit(1)
                                Spacer()
                                Text(cls.room)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.todayExamTitle != nil ? "exclamationmark.triangle.fill" : "book.closed.fill")
                    .foregroundStyle(context.state.todayExamTitle != nil ? .red : .indigo)
            } compactTrailing: {
                if let examTime = context.state.todayExamTime {
                    Text(examTime)
                        .font(.caption2.bold())
                        .foregroundStyle(.red)
                } else {
                    Text("\(context.state.todayClasses.count) tiết")
                        .font(.caption2.bold())
                }
            } minimal: {
                Image(systemName: context.state.todayExamTitle != nil ? "exclamationmark.triangle.fill" : "calendar")
                    .foregroundStyle(context.state.todayExamTitle != nil ? .red : .indigo)
            }
        }
    }
}
