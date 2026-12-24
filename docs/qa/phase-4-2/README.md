# Giai đoạn 4.2 — Màn hình tải và chuyển map

Cả năm nhiệm vụ dùng lại ảnh xem trước và hiển thị một mẹo theo map. Windows tự bàn giao điều khiển. Bản Web đơn luồng vẽ màn hình trước khi tải và chờ thao tác khóa chuột. Chơi lại, quay về menu và hồi sinh dùng hiệu ứng mờ ngắn.

## Ảnh trong Godot

- [Expanded Library](images/expanded_library.jpg)
- [K17](images/intelligence_k17.jpg)
- [ISG Museum](images/isg_museum.jpg)
- [Museum Heist](images/museum.jpg)
- [Morning Grocery](images/grocery_morning.jpg)

## Kiểm thử và đo thời gian

HUD QA đạt 590 kiểm tra. QA Flow đạt 20 kiểm tra qua bốn lượt tải scene. Bài thử yêu cầu trùng và đường dẫn scene thiếu xác nhận nút Về menu đưa game về trạng thái có thể thao tác.

Một lượt chụp có render trên Windows ghi nhận thời gian từ khi yêu cầu đến khung hình đầu tiên trong khoảng 21–80 ms cho năm nhiệm vụ chính. Tổng thời gian trong cùng lượt đo nằm trong khoảng 1,14–5,11 giây. Các số liệu này thu được trong lúc chạy thêm các bài kiểm thử nền. Chưa có số đo đối chứng cùng điều kiện ở commit 3e2314a, RAM đỉnh và khung hình dài nhất trên toàn bộ ma trận.

Bản xuất và log nằm dưới `.local/phase-4-2/`.

- Map Flow đạt 282 kiểm tra qua 48 lượt tải scene và ba chu kỳ.
- Chrome headless vào được cả năm nhiệm vụ và khóa chuột sau khi nhấp. Không ghi nhận lỗi trang trong các lượt thử.
- Hai gói PCK Windows và Web đều tải được chín scene trong danh mục.
