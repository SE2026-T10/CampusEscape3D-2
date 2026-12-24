# Giai đoạn 4.1 — Cài đặt chung

Giao diện Điều khiển, Hình ảnh và Âm thanh dùng chung giữa menu chính và menu tạm dừng. Cấu hình mới đọc được ba tùy chọn của bản trước. Hai bản xuất dùng Godot 4.7.2.

| Kiểm tra | Kết quả |
| --- | --- |
| Kiểm tra script | Đạt, 425 script |
| Expanded Library Settings và HUD | Đạt, 0 lỗi |
| Map Flow | Đạt, 282 kiểm tra, 48 lượt tải scene |
| HUD QA | Đạt, 590 kiểm tra |
| Web và Windows | Đã xuất, cả hai gói PCK tải được 9 scene |
| Dung lượng PCK | 264.165.772 byte cho mỗi nền tảng |

Log headless ghi cảnh báo môi trường Windows khi đọc kho chứng chỉ. Bài kiểm tra cấu hình dùng tệp riêng theo tiến trình để xác minh lưu và đọc lại.

## Kiểm tra còn lại

- Đối chiếu bố cục có render ở các độ phân giải và tỷ lệ HUD đã chốt.
- Thử thao tác toàn màn hình, hoàn tác sau 15 giây và độ nhạy chuột trên bản chạy trực tiếp. Thử toàn màn hình và lưu cấu hình bằng trình duyệt.
- Đo ba mức đồ họa trên cả năm map và đánh giá hỗ trợ giới hạn FPS trên Web.
- Xem kết quả cuối của runner tích hợp trong log cục bộ.

Bản xuất và log kiểm tra PCK nằm trong .local/phase-4-1/. Log chạy headless nằm trong .local/phase41-*.log.
