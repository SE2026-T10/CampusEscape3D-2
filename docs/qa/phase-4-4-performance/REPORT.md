# Giai đoạn 4.4 — Thử giảm dung lượng texture

Đã giới hạn độ phân giải import ở 1024 cho bản đồ màu, normal và roughness hoặc ARM của bàn làm việc, đèn trần, hộp điện, kệ trưng bày và phần chậu cây trong Museum Heist. Giữ ảnh nguồn, mipmap và cấu hình kênh hiện có.

| PCK | Windows | Web |
|---|---:|---:|
| Bản xuất trước thay đổi | 266.773.536 byte | 266.773.536 byte |
| Bản thử | 224.840.496 byte | 224.840.496 byte |

Bản thử đạt 214,42 MiB. Chênh lệch thô là khoảng 39,99 MiB mỗi gói. Lượt xuất đối chứng trong sandbox có project.binary rỗng. Bản thử được xuất lại ngoài sandbox và vượt qua kiểm tra 9 scene trên cả Web và Windows. Cần tái xuất bản đối chứng hợp lệ với cùng quyền để chốt mức giảm chính thức.

Bản thử còn chờ ảnh so sánh và kiểm thử tương tác. Chưa xác nhận ngưỡng 210 MiB hoặc mục tiêu FPS. Phần hợp nhất tài nguyên, benchmark có render, tối ưu từng map, chất lượng đồ họa và chu kỳ bộ nhớ vẫn còn trong kế hoạch.

## Hợp nhất animation bảo vệ

Hai thư viện animation có cùng SHA-256. Scene bảo vệ Museum Heist nay tham chiếu bản do builder ISG tạo và đã được khai báo trong manifest. Đã bỏ bản sao Museum Heist. Hai bản xuất sau thay đổi đều có PCK 224.180.548 byte (213,80 MiB), giảm thêm 659.948 byte so với bản thử 1K. Các texture đường ống K17 còn tham chiếu từ mô hình GLB nên được giữ trong bản này.

## Kiểm tra bổ sung

- PCK cuối đạt 9/9 scene trên Windows và Web.
- QA Flow đạt 20 kiểm tra. HUD QA đạt 590 kiểm tra, 0 lỗi. Map Flow đạt 282 kiểm tra và 48 lượt tải, nhưng có cảnh báo 28 đối tượng còn tồn tại khi thoát. Điều kiện log sạch của runner CI vẫn chưa đạt.
- [Ảnh màu 2K trước tối ưu](images/before.png) và [ảnh màu 1K sau tối ưu](images/after.png) được trích từ hai PCK. Từ trái sang phải là bàn, đèn, hộp điện, kệ và chậu. Hàng trên là toàn bộ texture, hàng dưới là vùng giữa được phóng to. Màu và họa tiết lớn tương đương ở kích thước so sánh. Một số vùng sáng có nhiễu nén nhẹ. Đây là so sánh ảnh màu, phần nhìn dưới ánh sáng trong game và các kênh normal/roughness còn chờ nghiệm thu.
- Hai GLB đường ống K17 đều nhúng ba ảnh JPEG qua bufferView. Cả hai được tái tạo từ công cụ dựng asset và dùng trong scene môi trường. Giữ các ảnh K17 cho đến khi quy trình dựng lại và kiểm tra phụ thuộc của dữ liệu đã import xác nhận có thể dùng chung.

## Benchmark Windows tại điểm xuất phát

Godot 4.7.2 Compatibility, RTX 3050 Laptop, 1280 × 720, tắt VSync. Mỗi map có ba lượt đo 5 giây sau 2 giây làm nóng. Bài đo chạy từ source với cửa sổ thật. Đây là mẫu tại điểm xuất phát và có test headless chạy đồng thời, nên chỉ dùng làm số liệu sơ bộ.

| Map | Trung vị các lượt FPS | Trung vị các lượt p95 (ms) |
|---|---:|---:|
| expanded_library | 109.8 | 17.70 |
| intelligence_k17 | 203.0 | 10.25 |
| isg_museum | 103.4 | 16.32 |
| museum | 289.8 | 4.57 |
| grocery_morning | 182.9 | 9.62 |

Chưa có benchmark Web trong trình duyệt hoặc kết quả toàn tuyến. Chưa xác nhận kết quả cuối của bộ test tích hợp chính và bước dựng lại Expanded Library.
