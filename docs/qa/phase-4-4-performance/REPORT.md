# Giai đoạn 4.4 — Dung lượng và hiệu năng năm nhiệm vụ

Kết quả cập nhật ngày 23/12/2026 nằm ở [bảng đo theo tuyến](#benchmark-theo-tuyến). Các phần trước bảng ghi lại từng đợt thử theo thứ tự thời gian.

## Thử giảm dung lượng texture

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

## Ảnh trong game và kiểm tra dựng lại

Ba cặp ảnh render trực tiếp từ PCK Windows 2K và PCK Windows cuối, cùng camera, seed và độ phân giải 1280 × 720. Camera kiểm thử đứng yên và dùng đèn sẵn có của scene.

| Góc Museum Heist | Trước | Sau |
|---|---|---|
| Bàn và chậu cây | [2K](images/game-before-desk.png) | [1K](images/game-after-desk.png) |
| Cạnh kệ trưng bày | [2K](images/game-before-shelf.png) | [1K](images/game-after-shelf.png) |
| Đèn trần | [2K](images/game-before-lamp.png) | [1K](images/game-after-lamp.png) |

Ảnh bàn và chậu cho thấy màu và các chi tiết lớn tương đương. Góc kệ chỉ thấy mặt bên. Hộp điện và các góc nhìn khi di chuyển chưa có ảnh đối chiếu.

Expanded Library đạt `rebuild_level.py --check`. Scene lưu và navmesh khớp kết quả dựng từ nguồn.

### Tuyến camera Expanded Library trên Windows

Một lượt render 38 giây sau 5 giây làm nóng, 1280 × 720, 7 bảo vệ. FPS trung bình 142,9. Thời gian khung hình p95 12,40 ms và p99 16,61 ms. Test headless vẫn chạy cùng thời điểm. Kết quả dùng để tham khảo, còn thiếu đo toàn tuyến bốn map Windows và năm map Web. Runner tích hợp chính vẫn chưa in kết quả cuối tại thời điểm cập nhật.

## Tuyến ISG Museum và kết quả tích hợp cuối

ISG Museum trên Windows, 1280 × 720, VSync tắt, 9 bảo vệ, 180 giây đo sau 3 giây làm nóng. Tuyến benchmark được xác nhận hợp lệ, có giao tranh lớn T2 và ghi nhận truy đuổi. Thu được 26.599 khung hình, trung bình 147,77 FPS, p50 6,30 ms, p95 11,90 ms và p99 16,77 ms. Bộ test headless chạy đồng thời nên số liệu là tham khảo.

Runner chính kết thúc với mã 0 và in `All tests passed`. Rà log cuối không thấy dòng ERROR hoặc SCRIPT ERROR. Map Flow vẫn ghi cảnh báo 28 ObjectDB khi thoát, vì vậy chưa đủ điều kiện xác nhận toàn bộ runner CI có log sạch.

## Benchmark theo tuyến

Đo ở 1280 × 720. Mỗi dòng là một lượt hợp lệ. FPS là trung bình toàn lượt, p95 và p99 là thời gian khung hình tính bằng mili giây. Các lượt bị bắt, gián đoạn hoặc dùng lại bản ghi lỗi không được tính vào hai kết quả thắng Museum Heist và Morning Grocery.

### Windows

Godot 4.7.2, GL Compatibility, RTX 3050 Laptop, tắt VSync. Cả năm mẫu có p95 dưới 16,67 ms. Expanded Library và ISG có tác vụ headless chạy cùng lúc như đã ghi ở trên.

| Nhiệm vụ | Tuyến đo | FPS TB | p95 | p99 |
|---|---|---:|---:|---:|
| Expanded Library | Camera, 7 bảo vệ | 142,92 | 12,395 | 16,613 |
| K17 | Bảo trì, 137 điểm, thắng | 209,12 | 7,535 | 10,011 |
| ISG Museum | 180 giây, giao T2, truy đuổi | 147,77 | 11,899 | 16,765 |
| Museum Heist | 5 bảo vệ, lấy thẻ và thoát, thắng | 331,82 | 5,204 | 7,272 |
| Morning Grocery | Lấy 3 món và ra cửa sau, thắng | 245,96 | 7,020 | 10,498 |

Các log dưới `.local/phase-4-4-performance/` được giữ cục bộ.

- `dash-18.log` ghi 22.639 khung hình khi chơi, lấy thẻ, vị trí năm bảo vệ, qua vùng thoát và kết thúc ở trạng thái 3 (WIN). Công cụ điều khiển di chuyển theo tuyến mới và gọi tương tác trực tiếp ở cửa, thẻ và chỗ nấp. Lượt này kiểm tra luồng nhiệm vụ, chưa kiểm tra thao tác ngắm bằng chuột và bấm E tại từng điểm.
- `live-adaptive-grocery_morning.log` ghi 20.462 khung hình và WIN với seed 2, forced_vault=0, nhặt đồ bằng E. Dùng lại kết quả lượt thắng hợp lệ đã chạy trước Museum Heist.
- `k17-maintenance.log` ghi 80.540 khung hình, không bị bắt, có 4 tiếp viện và cảnh báo 3 ObjectDB khi thoát.

### Web

Chrome WebGL chạy tuần tự từng tuyến camera theo navmesh. ISG mở cửa và bật các liên kết điều hướng để camera đi hết tuyến. Các lượt này đo tải dựng hình, chưa xác nhận chơi thắng trên Web. Khác biệt về tuyến và cách điều khiển giới hạn khả năng so sánh trực tiếp với Windows.

| Nhiệm vụ | Mét | Khung hình | FPS TB | p95 | p99 |
|---|---:|---:|---:|---:|---:|
| Expanded Library | 172,80 | 2.470 | 49,61 | 31,055 | 43,850 |
| K17 | 234,77 | 2.127 | 30,91 | 48,865 | 79,505 |
| ISG Museum | 149,68 | 1.088 | 13,68 | 83,880 | 135,780 |
| Museum Heist | 131,48 | 2.668 | 51,06 | 21,635 | 28,085 |
| Morning Grocery | 114,53 | 1.579 | 50,81 | 28,690 | 34,560 |

Nguồn đo là `web-course-results.log` và `web-course-final-results.log`. Ba trong năm tuyến đạt p95 ≤ 33,33 ms. Ưu tiên tối ưu ISG Museum, sau đó là K17. K17 vượt 30 FPS trung bình nhưng vẫn có nhiều khung hình chậm. Cần đo lặp ba lượt cùng điều kiện trước khi kết luận hiệu năng ổn định.
