# Campus Escape 3D · Giai đoạn 2

Giao diện chung dùng bảng xanh than, tiêu điểm vàng và chữ tiếng Việt. Chơi ngay mở danh sách năm nhiệm vụ. Ảnh, phụ đề và mô tả cập nhật theo lựa chọn. Bắt đầu xác nhận map. Hướng dẫn chơi mở riêng từ menu chính. Hai biến thể K17 và ISG có trong mục Thử nghiệm của bản phát triển.

Bảng tạm dừng ghi tên map và thời gian chơi. Cài đặt dùng chung ba tùy chọn hiện có. Giữ Tab để đọc phím theo ngữ cảnh. Bảng kết quả dùng màu xanh hoặc đỏ và giữ dữ liệu của từng map. K17 đặt các thống kê dài dưới **Xem chi tiết**. ISG vẫn giữ bảng kết quả trên màn hình khi bị bắt hoặc khi thoát thiếu hiện vật. Các map có hồi sinh giữ bộ đếm và điểm trở lại riêng.

## Ảnh so sánh

| Màn hình | Giai đoạn 1 | Giai đoạn 2 |
| --- | --- | --- |
| Menu chính | [Danh sách cũ](../phase-1/images/web-menu.png) | [Menu chính](images/main-menu.png) |
| Chọn nhiệm vụ | [Danh sách cũ](../phase-1/images/web-menu.png) | [Thư viện](images/mission-selection.png) · [ISG Museum](images/mission-selection-isg.png) |
| Tạm dừng và cài đặt | — | [Tạm dừng](images/pause.png) · [Cài đặt](images/settings.png) |
| Hướng dẫn Tab | [Bảng K17 cũ](../phase-1/images/web-k17-controls.png) | [Bảng phím mới](images/controls.png) |
| Kết quả K17 | [Kết quả cũ](../phase-1/images/intelligence_k17-win.png) | [Kết quả mới](images/intelligence_k17-win.png) |
| Kết quả ISG | [Kết quả cũ](../phase-1/images/isg_museum-win.png) | [Kết quả mới](images/isg_museum-win.png) |

Ảnh xem trước là ảnh Godot 1280 × 720 lưu WebP, chụp gần vị trí xuất phát. Ảnh ISG hiện cho thấy cửa vào và đồng đội. Ảnh trước và sau ở bảng trên minh họa các màn tương ứng. Ảnh hướng dẫn Tab dùng hai map khác nhau để thể hiện nội dung theo ngữ cảnh.

## Nghiệm thu

| Hạng mục | Kết quả |
| --- | --- |
| Cấu trúc, script và Map Contract | 1.142 tham chiếu hợp lệ, 422 script biên dịch, Map Contract đạt. |
| Bộ kiểm thử tích hợp | All tests passed khi chạy với thư mục dữ liệu ghi được trong workspace. Lượt đầu thất bại hai kiểm tra lưu cấu hình. |
| Bố cục menu | Kiểm tra tiêu điểm và khả năng truy cập ở 1024 × 576, 1024 × 768, 1280 × 720 và 1920 × 1080 với bốn mức phóng 90–125%. |
| QA Flow | 20/20 trong Godot headless và lượt chạy có kết xuất. |
| Map Flow | 282/282, gồm 48 lượt tải qua ba chu kỳ. Hai biến thể thử nghiệm mở được ở bản phát triển. |
| Tình huống kết quả | 19 tình huống được tái tạo bằng kịch bản Godot. Đối chiếu thắng, thất bại, bị bắt và hồi phục theo từng map. |
| ISG | Kiểm thử hợp đồng đạt 67/67, gồm thử lại sau khi bị bắt và trở về menu sau khi không hoàn thành. |
| Windows | Đã mở đủ 5 nhiệm vụ và Hướng dẫn chơi từ menu của bản EXE. |
| Web | Chrome mở đủ 5 nhiệm vụ và Hướng dẫn chơi qua HTTP. Đã đối chiếu [ảnh của sáu lựa chọn](images/web-six-missions.png). Console không ghi lỗi ở sáu lượt. |
| PCK | Hai gói tải đủ 9 scene từ thư mục trống. Các tệp dành cho phát triển nằm ngoài gói. |

Mỗi PCK có **286.159.952 byte (272,90 MiB)**, tăng **1.670.948 byte (1,59 MiB)** so với Giai đoạn 1. Godot ghi cảnh báo lưu tệp lúc khởi tạo bộ xuất. Hai PCK sau đó đều qua kiểm tra tách khỏi source.

Ảnh kết quả được chụp bằng fixture thiết lập trạng thái, nên thời gian trong ảnh thường gần 0. Bản build, ảnh thô và log cục bộ nằm trong `.local/phase2-ui/`.
