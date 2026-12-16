# ISG Museum · Bảng tên và tương tác

Tên trên các bảng lấy từ hồ sơ nhiệm vụ. T1 và A2 dùng cùng mẫu khung và để lại khung trống. T3 và C2 biến mất cả khung và báo động một lần mỗi tác phẩm nếu hệ thống còn bật. Bảng tên T2 ở lại trên tường khi mang tranh đi.

Thiết bị cạnh cửa thang A và B nhận số vé bốn chữ số sau khi nhân viên cấp vé. Một lần nhập đúng cấp quyền đóng mở cả hai cửa. Kho phụ tiếp tục dùng ngày tháng theo lịch và báo động khi sai ba lần.

## Ảnh Godot

- [Phòng A](images/gallery-a-1280.png) · [Phòng C](images/gallery-c-1280.png)
- [Điêu khắc](images/sculpture-1280.png) · [Lịch sử](images/history-1280.png) · [Phòng nhân viên](images/desk-1280.png)
- [Cửa thang A](images/gate-a-1280.png) · [Bàn phím 720p](images/keypad-1280.png) · [Bàn phím 1080p](images/keypad-1920.png)

## Kiểm thử

Service 44/44, hiện vật 32/32, kho phụ 34/34 và chế độ chỉnh map 77/77. Kiểm tra dựng lại môi trường đạt chín scene. Gói Web 180.996.236 byte qua kiểm tra PCK chín scene. Kiểm tra kho phụ có cảnh báo dọn tài nguyên khi thoát và trả mã 0.

Bảng tên, bàn phím và phần trang trí cửa được tạo khi mở map để hai chế độ dùng cùng cấu hình. Ảnh ghi lại bản sau chỉnh sửa ở hai độ phân giải. Bộ chạy Web dùng lại HTML, JS và WASM Godot 4.7.2 từ lần xuất trước.

Kiểm tra hoạt ảnh NPC sau khi cập nhật bài thử nhập số vé đạt 67/67. Edge đã tải cả [bản thường](images/web-normal.png) và [bản chỉnh map](images/web-editing.png) từ menu qua HTTP cục bộ.

## Bảng tên, bản đồ và chỉ báo bảo vệ

Bảng Điêu khắc nằm trên mặt bệ hướng về cửa vào. Bảng Lịch sử nằm trên khoảng trống hai bên hộp. Bản đồ tự lưu khi đọc trong phòng dịch vụ và mở lại bằng M.

- [Điêu khắc](images/refinement-sculpture.png) và [Lịch sử](images/refinement-history.png)
- [Phòng A](images/refinement-gallery-a.png) và [phòng C](images/refinement-gallery-c.png)
- [Tầng 1](images/refinement-map-t1.png) và [tầng 2](images/refinement-map-t2.png)

Chỉ báo dùng góc và khoảng cách của GuardVision. Hình quạt là phép chiếu xấp xỉ lên mặt sàn bằng mẫu raycast. Camera phải thấy lính để biểu tượng, thanh và hình quạt hiện ra. Godot 4.7.2 đã xuất gói Web vào khu vực làm việc cục bộ.

Kiểm tra dịch vụ đạt 44/44 và kiểm tra hiện vật đạt 32/32. Kiểm tra chế độ chỉnh map đạt 77/77 và kiểm tra bảo vệ đạt 53/53, gồm ca vật cản che toàn bộ chỉ báo. Ảnh đợt này chụp trong Godot Compatibility ở 1280 × 720. Chưa có số đo thời gian khung hình cho kịch bản nhiều lính cùng hiện.
