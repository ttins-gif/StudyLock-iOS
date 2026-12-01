import SwiftUI

struct TimetableView: View {
    @EnvironmentObject var store: ScheduleStore
    @State private var selectedWeekday = ClassSession.vietnameseWeekday()
    @State private var showAddSheet = false

    private let weekdays = [2, 3, 4, 5, 6, 7, 8]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Weekday Picker
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(weekdays, id: \.self) { day in
                            Button {
                                selectedWeekday = day
                            } label: {
                                Text(ClassSession.weekdayLabel(day))
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(selectedWeekday == day ? Color.indigo : Color(.secondarySystemBackground))
                                    .foregroundStyle(selectedWeekday == day ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .padding()
                }

                let dayClasses = store.classes
                    .filter { $0.weekday == selectedWeekday }
                    .sorted { $0.startMinutes < $1.startMinutes }

                if dayClasses.isEmpty {
                    ContentUnavailableView(
                        "Không có lịch học",
                        systemImage: "calendar",
                        description: Text("Chưa có môn học nào vào \(ClassSession.weekdayLabel(selectedWeekday)).")
                    )
                } else {
                    List {
                        ForEach(dayClasses) { cls in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(cls.subject)
                                        .font(.headline)
                                    Spacer()
                                    Text("\(cls.startTime) - \(cls.endTime)")
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(.indigo)
                                }
                                Text("\(cls.room) \(cls.period.isEmpty ? "" : "• \(cls.period)")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !cls.lecturer.isEmpty {
                                    Text(cls.lecturer)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                store.deleteClass(id: dayClasses[idx].id)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Thời khóa biểu")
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
                AddClassSheet(defaultWeekday: selectedWeekday)
            }
        }
    }
}

struct AddClassSheet: View {
    @EnvironmentObject var store: ScheduleStore
    @Environment(\.dismiss) private var dismiss

    @State var weekday: Int
    @State private var subject = ""
    @State private var room = ""
    @State private var lecturer = ""
    @State private var startTime = "07:30"
    @State private var endTime = "09:30"
    @State private var period = "Tiết 1-3"

    init(defaultWeekday: Int) {
        _weekday = State(initialValue: defaultWeekday)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin môn học") {
                    TextField("Tên môn học", text: $subject)
                    TextField("Phòng học (VD: P.402)", text: $room)
                    TextField("Giảng viên (tùy chọn)", text: $lecturer)
                }
                Section("Thời gian") {
                    Picker("Thứ", selection: $weekday) {
                        ForEach(2...8, id: \.self) { day in
                            Text(ClassSession.weekdayLabel(day)).tag(day)
                        }
                    }
                    TextField("Giờ bắt đầu (HH:mm)", text: $startTime)
                    TextField("Giờ kết thúc (HH:mm)", text: $endTime)
                    TextField("Tiết (VD: Tiết 1-3)", text: $period)
                }
            }
            .navigationTitle("Thêm môn học")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        store.addClass(ClassSession(
                            subject: subject,
                            room: room,
                            lecturer: lecturer,
                            weekday: weekday,
                            startTime: startTime,
                            endTime: endTime,
                            period: period
                        ))
                        dismiss()
                    }
                    .disabled(subject.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
