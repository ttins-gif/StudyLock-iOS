import Foundation
import UIKit
import Vision

/// On-device Vision OCR helper to extract text lines from uploaded schedule/exam screenshots.
enum ScheduleOCRImporter {
    static func recognizeText(from image: UIImage) async throws -> [String] {
        guard let cgImage = image.cgImage else { return [] }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { req, err in
                if let err = err {
                    continuation.resume(throwing: err)
                    return
                }
                let observations = req.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: lines)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["vi-VN", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Best-effort parser to detect exam dates (dd/MM/yyyy) and time ranges (HH:mm-HH:mm) from OCR lines
    static func parseDetectedExams(from lines: [String]) -> [ExamItem] {
        let joined = lines.joined(separator: "\n")
        let dateRegex = try? NSRegularExpression(pattern: #"(\d{1,2})[/-](\d{1,2})[/-](20\d{2})"#)
        let timeRegex = try? NSRegularExpression(pattern: #"(\d{1,2}:\d{2})\s*[-–]\s*(\d{1,2}:\d{2})"#)

        var results: [ExamItem] = []
        for (idx, line) in lines.enumerated() {
            let nsLine = line as NSString
            let range = NSRange(location: 0, length: nsLine.length)
            if let dateMatch = dateRegex?.firstMatch(in: line, range: range) {
                let d = Int(nsLine.substring(with: dateMatch.range(at: 1))) ?? 1
                let m = Int(nsLine.substring(with: dateMatch.range(at: 2))) ?? 1
                let y = Int(nsLine.substring(with: dateMatch.range(at: 3))) ?? 2026
                let isoDate = String(format: "%04d-%02d-%02d", y, m, d)

                var startTime = "08:00"
                var endTime = "09:30"
                if let timeMatch = timeRegex?.firstMatch(in: line, range: range) {
                    startTime = nsLine.substring(with: timeMatch.range(at: 1))
                    endTime = nsLine.substring(with: timeMatch.range(at: 2))
                }

                let subject = idx > 0 ? lines[idx - 1] : "Môn thi (\(isoDate))"
                results.append(ExamItem(
                    subject: subject,
                    date: isoDate,
                    startTime: startTime,
                    endTime: endTime,
                    room: "Xem ảnh gốc",
                    note: "Quét từ ảnh OCR"
                ))
            }
        }
        _ = joined
        return results
    }
}
