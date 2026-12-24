# Nghiệm thu Windows và Web

Mở checklist HTML cục bộ trong .local/phase-4-5, chọn nền tảng, chọn map rồi xuất JSON khi kết thúc. Bản game phải mở từ menu, đủ AI. Chỉ dùng bàn phím, chuột hoặc sự kiện đầu vào tương đương. Mỗi lượt ghi mã build, đường thoát, thời gian, số lần bị bắt, ảnh kết quả và lỗi. Không tính thao tác gọi hàm tương tác trực tiếp hay dựng cảnh.

| Nhiệm vụ | Windows WIN | Web WIN | Tình huống trọng tâm |
|---|---|---|---|
| Expanded Library | Chưa xác nhận | Chưa xác nhận | Cửa chính, bến hàng, đường bảo trì, câu đố, checkpoint |
| K17 | Chưa xác nhận | [04:54 · 0 lần bị bắt](gameplay/k17-web-result.png) | Sân chạy liên tục, hồi sức, vật che. Tuyến bảo trì, camera, phá hoại, hết giờ và thử lại |
| ISG Museum | Chưa xác nhận | Chưa xác nhận | Bốn hợp đồng, vé, T1/T2, báo động, kiểm tra khóa và dây sau hồi sinh |
| Museum Heist | [01:38 · 0 lần bị bắt](gameplay/museum-win-result.png) | [01:47 · 0 lần bị bắt](gameplay/museum-web-result.png) | Nhắm E vào thẻ cạnh tủ, ẩn nấp, trở về cửa chính |
| Morning Grocery | [00:49 · 0 lần bị bắt](gameplay/grocery-win-result.png) | [00:35 · 0 lần bị bắt](gameplay/grocery-web-result.png) | Có và không có két, báo động, thẻ, cửa sau và cửa kho |

## Đã đo trên bản QA

- [x] [Độ bền](stability/README.md) đạt 25 chu kỳ mỗi nền tảng, kèm 30 phút đứng tại cửa ISG. Còn thiếu kiểm tra di chuyển liên tục.
- [x] [Hiệu năng](performance/README.md) đã đo ba lượt mỗi cấu hình được thử. 1/5 map Web còn vượt ngưỡng.
- [x] [Thao tác từ menu](gameplay/README.md) đã vào đủ năm map trên cả hai bản phát hành.
- [ ] Xác nhận đủ lượt thắng. Đã đạt 5/10, còn 5 lượt.

## Cần kiểm tra thêm trên mỗi nền tảng

- Kiểm tra lưu cài đặt qua khởi động lại, khôi phục mặc định, chuyển tab, khóa chuột, phụ đề, toàn màn hình và hoàn tác sau 15 giây trên Windows.
- Đếm ba lần bị bắt, gồm nhiều bảo vệ cùng tiếp cận. Thời gian tiếp tục sau hồi sinh, bỏ qua lúc pause và chờ, tính cả chuẩn bị ở Museum Heist. Kiểm tra đứng yên ở kết quả, bỏ qua hoạt cảnh K17 và chơi lại từ đầu.
- Kiểm tra trực tiếp 1024×576 và 1024×768 ở 125%, 1280×720 ở 100%, 1366×768 ở 110%, 1920×1080 ở 100%, 2560×1440 ở 90%.
