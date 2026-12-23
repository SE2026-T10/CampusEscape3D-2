# Nghiệm thu Windows và Web

Mở checklist HTML cục bộ trong .local/phase-4-5, chọn nền tảng, chọn map rồi xuất JSON khi kết thúc. Bản game phải mở từ menu, đủ AI. Chỉ dùng bàn phím, chuột hoặc sự kiện đầu vào tương đương. Mỗi lượt ghi mã build, đường thoát, thời gian, số lần bị bắt, ảnh kết quả và lỗi. Không tính thao tác gọi hàm tương tác trực tiếp hay dựng cảnh.

| Nhiệm vụ | Windows WIN | Web WIN | Tình huống trọng tâm |
|---|---|---|---|
| Expanded Library | Chưa xác nhận | Chưa xác nhận | Cửa chính, bến hàng, đường bảo trì, câu đố, checkpoint |
| K17 | Chưa xác nhận | Chưa xác nhận | Sân chạy liên tục, hồi sức, vật che. Tuyến bảo trì, camera, phá hoại, hết giờ và thử lại |
| ISG Museum | Chưa xác nhận | Chưa xác nhận | Bốn hợp đồng, vé, T1/T2, báo động, kiểm tra khóa và dây sau hồi sinh |
| Museum Heist | Chưa xác nhận | Chưa xác nhận | Nhắm E vào thẻ cạnh tủ, ẩn nấp, trở về cửa chính |
| Morning Grocery | Chưa xác nhận | Chưa xác nhận | Có và không có két, báo động, thẻ, cửa sau và cửa kho |

## Mỗi nền tảng

- Kiểm tra lưu cài đặt qua khởi động lại, khôi phục mặc định, chuyển tab, khóa chuột, phụ đề, toàn màn hình và hoàn tác sau 15 giây trên Windows.
- Đếm ba lần bị bắt, gồm nhiều bảo vệ cùng tiếp cận. Thời gian tiếp tục sau hồi sinh, bỏ qua lúc pause và chờ, tính cả chuẩn bị ở Museum Heist. Kiểm tra đứng yên ở kết quả, bỏ qua hoạt cảnh K17 và chơi lại từ đầu.
- Chạy từng map qua năm vòng bị bắt, hồi sinh, chơi lại, về menu và đổi map. Theo dõi bộ nhớ tại cùng thời điểm sau mỗi vòng và chơi liên tục 30 phút.
- Đo ba lượt mỗi tuyến ở 720p sau làm nóng, từng tiến trình riêng. Lấy trung vị p95. Windows Cao ≤ 16,67 ms, Web ≤ 33,33 ms. Đo đủ ba mức Web cho ISG và K17. Ghi mức cao nhất đạt, không dùng số liệu camera để thay lượt thắng.
- Kiểm tra trực tiếp 1024×576 và 1024×768 ở 125%, 1280×720 ở 100%, 1366×768 ở 110%, 1920×1080 ở 100%, 2560×1440 ở 90%.
