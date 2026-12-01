# StudyLock (iOS)

Ứng dụng iPhone hiển thị **Lịch học**, **Lịch thi** và **Nhắc nhở Deadline**, hỗ trợ ghim **Pop-up Màn hình khóa (Live Activity + Dynamic Island + Lock Screen Widget)** và **tự động đồng bộ dữ liệu từ GitHub**.

## Tính năng nổi bật

1. **Pop-up Màn hình khóa (Live Activity & Dynamic Island)**:
   - Hiển thị danh sách tiết học có trong ngày hôm nay trực tiếp trên màn hình khóa.
   - Hỗ trợ thêm Lock Screen Widget (`accessoryRectangular`, `accessoryInline`, `accessoryCircular`).
2. **Ưu tiên Lịch thi & Tự động ẩn khi qua ngày**:
   - Ngày nào có lịch thi, banner **LỊCH THI HÔM NAY** màu đỏ nổi bật sẽ luôn ghim trên đầu app và trên màn hình khóa.
   - Qua ngày thi, môn thi đó sẽ **tự động ẩn**, không hiển thị lại nữa.
3. **Nhắc nhở Deadline thông minh**:
   - Tự động đặt thông báo nhắc nhở trước hạn **24 giờ**, **3 giờ**, và **30 phút**.
   - Nhắc lịch thi vào 20:00 tối hôm trước và 1 giờ trước giờ thi.
4. **Cập nhật lịch cực nhanh từ ảnh**:
   - **Cách 1 (Đồng bộ qua GitHub):** Chỉ cần gửi ảnh lịch học / lịch thi cho AI → AI cập nhật file [`data/schedule.json`](data/schedule.json) và push lên GitHub → Mở app bấm nút đồng bộ là có lịch mới ngay, không cần cài lại app!
   - **Cách 2 (Quét trực tiếp trên iPhone):** Bấm biểu tượng ảnh trong app để quét ảnh bằng Apple Vision OCR.

## Cách cài đặt lên iPhone

Mỗi khi code được đẩy lên GitHub, **GitHub Actions** sẽ tự động biên dịch file `StudyLock.ipa` (unsigned):
1. Vào tab **Actions** trên repo GitHub này → chọn lần build mới nhất → tải **StudyLock-iOS-IPA**.
2. Cài file `StudyLock.ipa` lên iPhone bằng **SideStore**, **AltStore**, **Sideloadly**, hoặc **TrollStore** (hoặc mở trên macOS bằng `xcodegen generate && open StudyLock.xcodeproj` để build trực tiếp qua Xcode).
