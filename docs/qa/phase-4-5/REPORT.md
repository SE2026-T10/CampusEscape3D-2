# Giai đoạn 4.5 · Kiểm thử cục bộ

**Chưa đủ điều kiện phát hành.** Mốc b91afb8, Godot 4.7.2 official. Commit dcc6e8d chỉ thay đổi công cụ HUD. Xem [lỗi](BUGS.md), [19 ảnh kết quả](IMAGES.md) và [kiểm thử trực tiếp](CHECKLIST.md).

| Kiểm tra | Kết quả |
|---|---|
| Layout, script, Map Contract | 1.151 tham chiếu, 428 script, contract đạt |
| QA Flow | 20 kiểm tra, 4 lượt tải |
| Map Flow | 282 kiểm tra, 48 lượt tải, **không đạt tiêu chí log sạch** |
| Expanded Library | CHECK PASSED, scene và navmesh khớp, đã khôi phục tệp |
| HUD dựng sẵn | 1.964 kiểm tra, 0 lỗi, 5 map × 3 trạng thái × 24 cấu hình |
| Menu | 96 cấu hình, kiểm tra giới hạn nút ở trang chính, chọn map, hướng dẫn và cài đặt |
| Kết quả | Đủ 19 trạng thái × 24 cấu hình. Kiểm tra panel hiện và giới hạn nút, ảnh ở 720p |
| Windows Desktop và Web | 224.180.548 byte mỗi PCK, tải 9/9 scene mỗi gói từ thư mục trống |

## Phạm vi bằng chứng

Các lượt dựng màn kết quả điều khiển trạng thái nhiệm vụ và tạm dừng hồi sinh để kiểm tra bố cục. Thời gian và tiến độ hiển thị trong ảnh là dữ liệu thử. Chưa xác nhận bằng mắt mọi dòng chữ, giao diện tạm dừng và màn tải ở mọi kích thước.

Trên Chrome headless qua localhost, đã vào được năm map và xác nhận khóa chuột. ISG và Grocery lần đầu báo lỗi promise khi chạy SwiftShader. Thử riêng với Chrome mặc định và tăng thời gian chờ từ 14 lên 32 giây thì cả hai đạt. Hai biến đã thay đổi nên chưa xác định nguyên nhân. Ảnh sau nhấp theo thứ tự [Library](screenshots/web-0.jpg), [K17](screenshots/web-1.jpg), [ISG](screenshots/web-2.jpg), [Museum Heist](screenshots/web-3.jpg), [Grocery](screenshots/web-4.jpg).

Chưa có lượt thắng được xác nhận trên bản xuất bằng phím và chuột. Chưa chốt kiểm thử độ bền, kiểm thử thao tác Windows, hiệu năng ba lượt, mức đồ họa Web, các trường hợp đặc thù và kiểm tra tương tác trong checklist. Không dùng lại FPS hoặc chiến thắng giả lập từ đợt trước. Log và công cụ thử cục bộ ở .local/phase-4-5/.

## Bộ tích hợp

Lượt đầu báo 4 lỗi. Việc chạy kiểm tra dựng lại thư viện song song khiến ba kiểm tra đọc trúng scene trung gian. Sau khi khôi phục scene, kiểm tra riêng Expanded Graybox đạt và navmesh lưu sẵn khớp 4.777,2 m². Chỉ chạy dựng lại sau khi runner kết thúc.

K17 kiểm tra hộp thoại bộ đàm bằng nhịp vật lý dù HUD cập nhật ở nhịp hiển thị. Commit ae0a593 chờ HUD cập nhật trước cả hai lần đối chiếu. K17 Security đạt 57/57 ba lượt liên tiếp. Bộ tích hợp chạy lại độc lập in All tests passed, mã 0, không có SCRIPT ERROR hoặc ERROR trong integration-final.log. Map Flow chạy riêng vẫn chặn CI.
