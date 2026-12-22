# Giai đoạn 2.3 — Hồi sinh trong ISG Museum

Bảo vệ bắt được người chơi sẽ kích hoạt bảng đếm ngược 2,5 giây, rồi đưa người chơi về cổng. Lượt chơi giữ hợp đồng, số vé sự kiện, bản đồ đã lưu, thời gian và số lần bị bắt. Scene được tải lại để trả thẻ tầng 2, chìa khóa, dây, hiện vật, cửa, kính, báo động và bảo vệ về trạng thái ban đầu.

## Ảnh Godot

- [Bị bắt](images/isg_museum-caught.png)
- [Quay lại cổng](images/isg_museum-respawn.png)
- [Hoàn thành](images/isg_museum-win.png)
- [Thoát thiếu hiện vật](images/isg_museum-fail.png)
- [Thoát khi chưa nhận hợp đồng](images/isg_museum-unassigned.png)

## Kiểm tra

- Hợp đồng 70/70, gồm ba lần bị bắt liên tiếp, chống đếm trùng và khôi phục hợp đồng, số vé, bản đồ cùng thời gian.
- T2 82/82, gồm trường hợp bảo vệ bắt khi đang mang tranh. Demo 69/69, phòng nhân viên 73/73 và chế độ chỉnh map 79/79.
- QA Flow 20/20 và Map Flow 282/282.
- Các gói Web và Windows qua kiểm tra tải chín scene. Bản Windows mở ISG từ menu thành công.
- Lượt chụp cuối tái tạo trạng thái bị bắt, hồi sinh và kết quả trong Godot ở 1280 × 720. Lượt chụp đầu phát hiện lỗi khi node bị giải phóng trong lúc chờ navmesh. Đã bổ sung kiểm tra vòng đời node và chạy lại lượt chụp.

Đã mở ISG từ menu trên Chrome tại lượt chạy lại với hồ sơ trình duyệt mới. Lượt đầu hết thời gian chờ khởi động Web.
Kiểm tra riêng xác nhận cả bốn hợp đồng đều giữ số vé. Người chơi cần lấy lại chìa khóa, dây và thẻ tầng 2 sau khi bị bắt.

Bộ kiểm thử tích hợp kết thúc với **All tests passed**.
