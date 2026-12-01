import SwiftUI
import PhotosUI

struct ImageImportView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var recognizedLines: [String] = []
    @State private var detectedExams: [ExamItem] = []
    @State private var isScanning = false
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        VStack(spacing: 10) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.largeTitle)
                                .foregroundStyle(.indigo)
                            Text("Chọn ảnh lịch học / lịch thi từ iPhone")
                                .font(.headline)
                            Text("App sẽ tự động quét chữ (Vision OCR) để nhận diện ngày thi & giờ học.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if isScanning {
                        ProgressView("Đang quét ảnh bằng Apple Vision OCR...")
                    }

                    if !detectedExams.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Phát hiện \(detectedExams.count) lịch thi")
                                    .font(.headline)
                                Spacer()
                                Button("Lưu tất cả") {
                                    for exam in detectedExams {
                                        store.addExam(exam)
                                    }
                                    Task {
                                        await notifications.rescheduleAll(store: store)
                                        if #available(iOS 16.2, *) {
                                            _ = await store.startOrUpdateLiveActivity()
                                        }
                                    }
                                    statusMessage = "Đã thêm \(detectedExams.count) lịch thi!"
                                    detectedExams = []
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            ForEach(detectedExams) { exam in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exam.subject).font(.subheadline.bold())
                                    Text("\(exam.displayDate) • \(exam.startTime)-\(exam.endTime)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }

                    if !recognizedLines.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Nội dung quét được từ ảnh")
                                .font(.headline)
                            Text(recognizedLines.joined(separator: "\n"))
                                .font(.caption.monospaced())
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    if let msg = statusMessage {
                        Text(msg)
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)
                    }
                }
                .padding()
            }
            .navigationTitle("Nhập lịch từ ảnh")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
            .onChange(of: selectedItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    isScanning = true
                    defer { isScanning = false }
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        selectedImage = uiImage
                        do {
                            let lines = try await ScheduleOCRImporter.recognizeText(from: uiImage)
                            recognizedLines = lines
                            detectedExams = ScheduleOCRImporter.parseDetectedExams(from: lines)
                        } catch {
                            statusMessage = "Lỗi OCR: \(error.localizedDescription)"
                        }
                    }
                }
            }
        }
    }
}
