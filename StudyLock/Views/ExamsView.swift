import SwiftUI

struct ExamsView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager
    @State private var showAddSheet = false

    var body: some View {
        NavigationStack {
            let active = store.activeExams()
            Group {
                if active.isEmpty {
                    ContentUnavailableView(
                        "Không có lịch thi sắp tới",
                        systemImage: "checkmark.seal.fill",
                        description: Text("Các môn thi đã qua ngày sẽ tự động ẩn đi để bạn dễ quan sát.")
                    )
                } else {
                    List {
                        ForEach(active) { exam in
                            let isToday = exam.isToday()
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(exam.subject)
                                        .font(.headline)
                                        .foregroundStyle(isToday ? .red : .primary)
                                    Spacer()
                                    if isToday {
                                        Text("HÔM NAY")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.red)
                                            .foregroundStyle(.white)
                                            .clipShape(Capsule())
                                    } else if let days = exam.daysUntil() {
                                        Text("Còn \(days) ngày")
                                            .font(.caption.bold())
                                            .foregroundStyle(.orange)
                                    }
                                }

                                HStack(spacing: 12) {
                                    Label(exam.displayDate, systemImage: "calendar")
                                    Label("\(exam.startTime) - \(exam.endTime)", systemImage: "clock")
                                }
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    Label(exam.room, systemImage: "mappin.and.ellipse")
                                    if !exam.seat.isEmpty {
                                        Text("• \(exam.seat)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)

                                if !exam.note.isEmpty {
                                    Text(exam.note)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                store.deleteExam(id: active[idx].id)
                            }
                            Task { await notifications.rescheduleAll(store: store) }
                        }
                    }
                }
            }
            .navigationTitle("Lịch thi")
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
                AddExamSheet()
            }
        }
    }
}

struct AddExamSheet: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.dismiss) private var dismiss

    @State private var subject = ""
    @State private var examDate = Date()
    @State private var startTime = "08:00"
    @State private var endTime = "09:30"
    @State private var room = ""
    @State private var seat = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin môn thi") {
                    TextField("Môn thi", text: $subject)
                    DatePicker("Ngày thi", selection: $examDate, displayedComponents: .date)
                    TextField("Giờ bắt đầu (HH:mm)", text: $startTime)
                    TextField("Giờ kết thúc (HH:mm)", text: $endTime)
                }
                Section("Địa điểm & Ghi chú") {
                    TextField("Phòng thi", text: $room)
                    TextField("Số báo danh / Ghế (tùy chọn)", text: $seat)
                    TextField("Ghi chú (tùy chọn)", text: $note)
                }
            }
            .navigationTitle("Thêm lịch thi")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        let isoDate = ExamItem.dateFormatter.string(from: examDate)
                        store.addExam(ExamItem(
                            subject: subject,
                            date: isoDate,
                            startTime: startTime,
                            endTime: endTime,
                            room: room,
                            seat: seat,
                            note: note
                        ))
                        Task {
                            await notifications.rescheduleAll(store: store)
                            if #available(iOS 16.2, *) {
                                _ = await store.startOrUpdateLiveActivity()
                            }
                        }
                        dismiss()
                    }
                    .disabled(subject.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
