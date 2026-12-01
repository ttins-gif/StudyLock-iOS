import SwiftUI

struct DeadlinesView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager
    @State private var showAddSheet = false

    var body: some View {
        NavigationStack {
            List {
                let upcoming = store.deadlines.filter { !$0.isCompleted }
                    .sorted { ($0.parsedDueDate ?? .distantFuture) < ($1.parsedDueDate ?? .distantFuture) }
                let completed = store.deadlines.filter { $0.isCompleted }

                Section("Cần làm (\(upcoming.count))") {
                    if upcoming.isEmpty {
                        Text("Không có deadline nào đang chờ 🎉")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(upcoming) { item in
                            DeadlineRow(item: item) {
                                store.toggleDeadline(id: item.id)
                                Task { await notifications.rescheduleAll(store: store) }
                            }
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                store.deleteDeadline(id: upcoming[idx].id)
                            }
                            Task { await notifications.rescheduleAll(store: store) }
                        }
                    }
                }

                if !completed.isEmpty {
                    Section("Đã hoàn thành (\(completed.count))") {
                        ForEach(completed) { item in
                            DeadlineRow(item: item) {
                                store.toggleDeadline(id: item.id)
                                Task { await notifications.rescheduleAll(store: store) }
                            }
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                store.deleteDeadline(id: completed[idx].id)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Nhắc nhở Deadline")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddDeadlineSheet()
            }
        }
    }
}

struct DeadlineRow: View {
    let item: DeadlineItem
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isCompleted ? .green : .indigo)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.title)
                        .font(.headline)
                        .strikethrough(item.isCompleted)
                        .foregroundStyle(item.isCompleted ? .secondary : .primary)
                    Spacer()
                    Text(item.priority.label)
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(priorityColor.opacity(0.15))
                        .foregroundStyle(priorityColor)
                        .clipShape(Capsule())
                }

                Text(item.course)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack {
                    Image(systemName: "clock.badge.exclamationmark")
                    Text(item.displayDueDate)
                    if item.isOverdue {
                        Text("• QUÁ HẠN")
                            .bold()
                            .foregroundStyle(.red)
                    }
                }
                .font(.caption)
                .foregroundStyle(item.isOverdue ? .red : .secondary)

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var priorityColor: Color {
        switch item.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .blue
        }
    }
}

struct AddDeadlineSheet: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var course = ""
    @State private var dueDate = Date().addingTimeInterval(24 * 3600)
    @State private var priority: DeadlinePriority = .medium
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Nội dung") {
                    TextField("Tên bài tập / đồ án", text: $title)
                    TextField("Môn học", text: $course)
                    DatePicker("Hạn chót", selection: $dueDate)
                    Picker("Mức độ ưu tiên", selection: $priority) {
                        ForEach(DeadlinePriority.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }
                    TextField("Ghi chú (tùy chọn)", text: $notes)
                }
            }
            .navigationTitle("Thêm Deadline")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        let iso = DeadlineItem.isoFormatter.string(from: dueDate)
                        store.addDeadline(DeadlineItem(
                            title: title,
                            course: course,
                            dueDate: iso,
                            priority: priority,
                            isCompleted: false,
                            notes: notes
                        ))
                        Task {
                            await notifications.rescheduleAll(store: store)
                            if #available(iOS 16.2, *) {
                                _ = await store.startOrUpdateLiveActivity()
                            }
                        }
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
