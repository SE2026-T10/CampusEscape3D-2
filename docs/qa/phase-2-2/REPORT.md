# Giai đoạn 2.2 · Kết quả nhiệm vụ

Bảng kết quả dùng chung nền xanh than, tiêu đề có biểu tượng trạng thái và tối đa ba dòng thống kê. **Xem chi tiết** mở phần nội dung có thể cuộn. Hai nút chính nằm ngang. K17 có thêm nút thử lại từ điểm lưu khi hết giờ. Bảng bị bắt và được hồi sinh hiển thị điểm trở lại cùng tiến độ từ bộ đếm thực tế.

## Ảnh Godot ở 1280 × 720

| Map | Hoàn thành | Thất bại hoặc bị bắt | Giai đoạn trước |
| --- | --- | --- | --- |
| Expanded Library | [Ảnh](images/expanded_library-win.png) | [Bị bắt](images/expanded_library-fail.png) | [Thắng](../phase-2/images/expanded_library-win.png) · [Bị bắt](../phase-2/images/expanded_library-fail.png) |
| K17 | [Ảnh](images/intelligence_k17-win.png) | [Hết giờ](images/intelligence_k17-fail.png) · [Bị bắt](images/intelligence_k17-caught.png) | [Thắng](../phase-2/images/intelligence_k17-win.png) · [Hết giờ](../phase-2/images/intelligence_k17-fail.png) |
| ISG Museum | [Ảnh](images/isg_museum-win.png) | [Thiếu hiện vật](images/isg_museum-fail.png) · [Bị bắt](images/isg_museum-caught.png) · [Chưa nhận nhiệm vụ](images/isg_museum-unassigned.png) | [Thắng](../phase-2/images/isg_museum-win.png) · [Thua](../phase-2/images/isg_museum-fail.png) |
| Museum Heist | [Ảnh](images/museum-win.png) | [Bị bắt](images/museum-fail.png) | [Thắng](../phase-2/images/museum-win.png) · [Bị bắt](../phase-2/images/museum-fail.png) |
| Morning Grocery | [Ảnh](images/grocery_morning-win.png) | [Bị bắt](images/grocery_morning-fail.png) | [Thắng](../phase-2/images/grocery_morning-win.png) · [Bị bắt](../phase-2/images/grocery_morning-fail.png) |
| Library Tutorial | [Ảnh](images/library_tutorial-win.png) | [Bị bắt](images/library_tutorial-fail.png) | [Thắng](../phase-2/images/library_tutorial-win.png) · [Bị bắt](../phase-2/images/library_tutorial-fail.png) |
| K17 thử nghiệm | [Ảnh](images/intelligence_k17_test-win.png) | [Hết giờ](images/intelligence_k17_test-fail.png) | [Thắng](../phase-2/images/intelligence_k17_test-win.png) · [Thua](../phase-2/images/intelligence_k17_test-fail.png) |
| ISG thử nghiệm | [Ảnh](images/isg_museum_test-win.png) | [Thiếu hiện vật](images/isg_museum_test-fail.png) | [Thắng](../phase-2/images/isg_museum_test-win.png) · [Thua](../phase-2/images/isg_museum_test-fail.png) |

Ảnh dùng kịch bản tái tạo trạng thái nên thời gian chơi gần 0. Các ảnh bị bắt có thanh vàng là thông báo hồi sinh hoặc quay lại khu chuẩn bị.

## Kiểm tra

- Chụp 19 tình huống trên 8 lựa chọn. Tất cả kịch bản chụp xác nhận đúng trạng thái và đích hồi sinh.
- QA Flow đạt 20 kiểm tra. Map Flow đạt 282 kiểm tra với 48 lượt tải.
- Kiểm tra bố cục có kết xuất ở 1024 × 576, 1024 × 768, 1280 × 720 và 1920 × 1080, mỗi kích thước chạy ở 90%, 100%, 110% và 125%. Nút hành động vẫn nằm trong khung nhìn khi mở chi tiết ở Expanded Library, K17 và ISG.
- Bản Web và Windows được xuất cục bộ. Phép kiểm tra gói tải 9 scene từ thư mục trống. Phép kiểm tra này chạy headless.

Bộ kiểm thử tích hợp trả về **All tests passed**. Đã mở năm nhiệm vụ chính từ menu trên Chrome qua HTTP và trong bản Windows. Morning Grocery trên Windows tải đúng ở lượt chạy riêng sau khi lượt đầu hết thời gian chờ của script tự động. Hai gói PCK đều có 286.164.416 byte.
