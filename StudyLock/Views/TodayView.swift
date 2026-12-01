import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager

    @State private var liveActivityStatus: String?
    @State private var showImageImporter = false

    private var todayTitle: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.dateFormat = "EEEE, dd/MM/yyyy"
        return df.string(from: Date()).capitalized
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // 1. EXAM TODAY BANNER (Always pinned & high-contrast when today has an exam!)
                    let examsToday = store.todayExams()
                    if !examsToday.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.white)
                                Text("LỊCH THI HÔM NAY")
                                    .font(.headline.bold())
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("ƯU TIÊN")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.white.opacity(0.25))
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }

                            ForEach(examsToday) { exam in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(exam.subject)
                                        .font(.title3.bold())
                                        .foregroundStyle(.white)
                                    HStack(spacing: 12) {
                                        Label("\(exam.startTime) - \(exam.endTime)", systemImage: "clock.fill")
                                        Label(exam.room, systemImage: "mappin.and.ellipse")
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.92))
                                    if !exam.seat.isEmpty || !exam.note.isEmpty {
                                        Text([exam.seat, exam.note].filter { !$0.isEmpty }.joined(separator: " • "))
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.85))
                                    }
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.black.opacity(0.18))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(16)
                        .background(
                            LinearGradient(
                                colors: [Color.red, Color.orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .red.opacity(0.25), radius: 8, y: 4)
                    }

                    // 2. LOCK SCREEN POP-UP CONTROL CARD
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Pop-up Màn hình khóa", systemImage: "lock.iphone")
                                .font(.headline)
                            Spacer()
                            Button {
                                Task {
                                    if #available(iOS 16.2, *) {
                                        liveActivityStatus = await store.startOrUpdateLiveActivity()
                                    }
                                }
                            } label: {
                                Label("Ghim ngay", systemImage: "pin.fill")
                                    .font(.subheadline.bold())
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.indigo)
                        }

                        Text("Hiển thị toàn bộ tiết học hôm nay (và cảnh báo lịch thi nếu có) trực tiếp trên màn hình khóa & Dynamic Island.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if let status = liveActivityStatus {
                            Text(status)
                                .font(.caption.bold())
                                .foregroundStyle(.indigo)
                        }
                    }
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // 3. TODAY'S CLASSES
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Tiết học hôm nay")
                                .font(.title3.bold())
                            Spacer()
                            Text("\(store.todayClasses().count) môn")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        let classesToday = store.todayClasses()
                        if classesToday.isEmpty {
                            ContentUnavailableView(
                                "Không có tiết học hôm nay",
                                systemImage: "sun.max.fill",
                                description: Text("Bạn rảnh hôm nay! Hãy kiểm tra tab Deadline hoặc Lịch thi nhé.")
                            )
                            .frame(minHeight: 160)
                        } else {
                            ForEach(classesToday) { cls in
                                ClassRowCard(session: cls)
                            }
                        }
                    }

                    // 4. NEXT DEADLINE PREVIEW
                    if let nextDL = store.activeDeadlines.first {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Deadline sắp tới", systemImage: "bell.badge.fill")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(nextDL.title)
                                        .font(.subheadline.bold())
                                    Text("\(nextDL.course) • \(nextDL.displayDueDate)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(nextDL.priority.label)
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(nextDL.priority == .high ? Color.red.opacity(0.15) : Color.orange.opacity(0.15))
                                    .foregroundStyle(nextDL.priority == .high ? .red : .orange)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(16)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    if let msg = store.syncMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("StudyLock")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(todayTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showImageImporter = true
                    } label: {
                        Image(systemName: "photo.badge.plus")
                    }

                    Button {
                        Task {
                            await store.syncFromGitHub()
                            await notifications.rescheduleAll(store: store)
                            if #available(iOS 16.2, *) {
                                liveActivityStatus = await store.startOrUpdateLiveActivity()
                            }
                        }
                    } label: {
                        if store.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                    }
                }
            }
            .sheet(isPresented: $showImageImporter) {
                ImageImportView()
            }
        }
    }
}

struct ClassRowCard: View {
    let session: ClassSession

    var body: some View {
        let status = session.status()
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(session.startTime)
                    .font(.subheadline.bold().monospacedDigit())
                Text(session.endTime)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(width: 56)

            Rectangle()
                .fill(status == .ongoing ? Color.green : (status == .upcoming ? Color.indigo : Color.gray.opacity(0.4)))
                .frame(width: 4)
                .clipShape(Capsule())

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(session.subject)
                        .font(.headline)
                        .foregroundStyle(status == .finished ? .secondary : .primary)
                    Spacer()
                    Text(status.rawValue)
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(status == .ongoing ? Color.green.opacity(0.18) : Color.secondary.opacity(0.12))
                        .foregroundStyle(status == .ongoing ? .green : .secondary)
                        .clipShape(Capsule())
                }

                HStack(spacing: 10) {
                    Label(session.room, systemImage: "building.2")
                    if !session.period.isEmpty {
                        Text("• \(session.period)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if !session.lecturer.isEmpty {
                    Text(session.lecturer)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
