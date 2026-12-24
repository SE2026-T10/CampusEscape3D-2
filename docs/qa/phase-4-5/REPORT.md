# Giai đoạn 4.5 · Kiểm thử cục bộ

**Đã chạy được cả năm nhiệm vụ, còn thiếu bằng chứng nghiệm thu.** [Kết quả cập nhật](#lượt-kiểm-tra-tiếp-theo) và [các lượt cần thử thêm](CHECKLIST.md).

## Mốc đối chứng

Bản phát hành kiểm thử `555a882` trên Godot 4.7.2 official. Kết quả bố cục và ảnh màn hình kết quả kế thừa từ đợt trước (`b91afb8`, công cụ HUD `dcc6e8d`). Xem [lỗi](BUGS.md), [19 ảnh kết quả](IMAGES.md) và [kiểm thử trực tiếp](CHECKLIST.md).

| Kiểm tra | Kết quả |
|---|---|
| Layout, script, Map Contract | 1.151 tham chiếu, 428 script, contract đạt |
| QA Flow | 20 kiểm tra, 4 lượt tải |
| Map Flow | 3 lượt liên tiếp, mỗi lượt đạt 282/282, tải 48 scene, log sạch |
| Expanded Library | CHECK PASSED, scene và navmesh khớp, đã khôi phục tệp |
| HUD dựng sẵn | 1.964 kiểm tra, 0 lỗi, 5 map × 3 trạng thái × 24 cấu hình |
| Menu | 96 cấu hình, kiểm tra giới hạn nút ở trang chính, chọn map, hướng dẫn và cài đặt |
| Kết quả | Đủ 19 trạng thái × 24 cấu hình. Kiểm tra panel hiện và giới hạn nút, ảnh ở 720p |
| Windows Desktop và Web | 224.180.548 byte mỗi PCK, tải 9/9 scene mỗi gói từ thư mục trống |

## Phạm vi bằng chứng

Các lượt dựng màn kết quả điều khiển trạng thái nhiệm vụ và tạm dừng hồi sinh để kiểm tra bố cục. Thời gian và tiến độ hiển thị trong ảnh là dữ liệu thử. Chưa xác nhận bằng mắt mọi dòng chữ, giao diện tạm dừng và màn tải ở mọi kích thước.

### Kết quả ban đầu ngày 24/12/2026

| Hạng mục | Windows | Web |
|---|---|---|
| [Thử bằng phím và chuột](gameplay/README.md) | Đã vào 5/5 map, [thắng Museum Heist](gameplay/museum-win-result.png) | Đã vào và khóa chuột 5/5 map, [thắng Museum Heist](gameplay/museum-web-result.png) |
| [Thử bắt, hồi sinh, chơi lại và về menu](stability/README.md) | 25/25 chu kỳ | 25/25 chu kỳ |
| ISG đứng yên, chín bảo vệ hoạt động | 1.800 giây | 1.802 giây |
| [Đo theo tuyến](performance/README.md) | 15 lượt, 5/5 đạt p95 ≤ 16,67 ms | 39 lượt, 1/5 đạt p95 ≤ 33,33 ms |

Windows đạt ngưỡng ở mức Cao trên RTX 3050. Trên Chrome dùng GPU Intel, chỉ Expanded Library đạt ở mức Cao. K17, ISG Museum, Museum Heist và Morning Grocery chưa đạt cả ở Trung bình và Thấp. Không thể quy chênh lệch chỉ cho nền tảng do hai GPU khác nhau.

Sau năm vòng qua đủ năm map, số node và resource tại menu ổn định. Bộ nhớ riêng tăng 49,8 MiB trên Windows và 87,3 MiB trên Web so với vòng đầu. Cần theo dõi thêm vì có cả lúc tăng lẫn giảm. Các chu kỳ và phép đo render sử dụng bản QA riêng. Phép thử 30 phút tại điểm xuất phát chỉ đánh giá độ bền khi đứng yên.

Đã [lấy đủ ba món ở Morning Grocery trên Web](gameplay/grocery-three.png) nhưng chưa thoát ở lượt này. Các lượt sau đã xác nhận [thắng Morning Grocery trên Windows](gameplay/grocery-win-result.png) và [trên Web](gameplay/grocery-web-result.png). K17 đã [thoát qua cổng bảo trì trên Web](gameplay/k17-web-result.png). Đường rút qua sân vẫn cần thử trực tiếp. Chưa đủ căn cứ xếp lỗi gameplay khi nhân vật đi lệch tuyến hoặc bị bắt. Log, bản xuất và công cụ thử ở `.local/phase-4-5/`.

### Mốc trước khi sửa CI

Ở lượt cũ qua localhost, ISG và Grocery báo lỗi promise khi dùng SwiftShader. Chạy lại bằng Chrome mặc định và tăng thời gian chờ từ 14 lên 32 giây thì cả hai vào được. Chưa tách riêng ảnh hưởng của hai thay đổi. Ảnh cũ sau nhấp [Library](screenshots/web-0.jpg), [K17](screenshots/web-1.jpg), [ISG](screenshots/web-2.jpg), [Museum Heist](screenshots/web-3.jpg), [Grocery](screenshots/web-4.jpg).

## Lịch sử kiểm tra tích hợp

Lượt đầu báo 4 lỗi. Việc chạy kiểm tra dựng lại thư viện song song khiến ba kiểm tra đọc trúng scene trung gian. Sau khi khôi phục scene, kiểm tra riêng Expanded Graybox đạt và navmesh lưu sẵn khớp 4.777,2 m². Chỉ chạy dựng lại sau khi runner kết thúc.

K17 kiểm tra hộp thoại bộ đàm bằng nhịp vật lý dù HUD cập nhật ở nhịp hiển thị. Commit ae0a593 chờ HUD cập nhật trước cả hai lần đối chiếu. K17 Security đạt 57/57 ba lượt liên tiếp. Bộ tích hợp chạy lại độc lập in All tests passed, mã 0, không có SCRIPT ERROR hoặc ERROR trong integration-final.log.

## Kiểm tra lại trên 555a882

Đã chạy lại kiểm tra cấu trúc, script, hợp đồng map, ba lượt Map Flow, bộ tích hợp, QA Flow và kiểm tra dựng lại thư viện. Bộ tích hợp kết thúc với `All tests passed`, không có `SCRIPT ERROR` hoặc `ERROR`. Dựng lại thư viện sau khi bộ tích hợp kết thúc. Xem [QA45-01](BUGS.md) và [CI cho PR #81](https://github.com/SE2026-T10/CampusEscape3D-2/actions/runs/51526006542). GitHub xác nhận đạt cả ba bước kiểm tra, xuất Windows và xuất Web. Các bước triển khai và phát hành được bỏ qua.

Hai PCK phát hành Windows và Web đã kiểm tra từ thư mục trống bằng `tools/ci/check_pack.gd`. Cả hai đạt 9/9 và có SHA-256 `7301c8c4cce09ec6ab7718a9b0611bc2ef9ea12a32f88b6caa9bb3277ac8bb67`. Sau CI, commit cục bộ `b3dbfed` chỉ sửa bước dọn dẹp bài thử kho ISG. Đã kiểm tra lại 428 script và chạy riêng bài thử kho ba lần. Bộ tích hợp toàn dự án bên trên ứng với `555a882`.

## Kiểm tra sau khi sửa hội thoại ISG

Bản cục bộ `b2547ea` xử lý [hộp thoại che phụ đề và thể lực](BUGS.md#qa45-05). Layout đạt 1.152 tham chiếu, Map Contract và 428 script đạt. Bài dịch vụ đạt 49/49, hợp đồng 134/134. HUD có render trên năm nhiệm vụ đạt 1.934 kiểm tra khi chạy không xuất ảnh. Mốc 1.964 ở đầu báo cáo thuộc lượt có xuất ảnh trước đó. Bản sửa này chưa có trong hai gói phát hành đo ở trên.

## Lượt kiểm tra tiếp theo

**Đã xác nhận 5/10 lượt thắng.** Đã thử lại tám trường hợp còn thiếu trên hai bản phát hành `555a882` với bảo vệ hoạt động. [Ảnh và các mốc đạt được](gameplay/README.md) tách riêng các lần lấy đủ đồ, mở cửa và bị bắt. Chỉ tính lượt kết thúc ở màn hoàn thành nhiệm vụ.

Còn thiếu Expanded Library và ISG Museum ở cả hai nền tảng, cùng K17 trên Windows. K17 đã đến [điểm lưu B1](gameplay/k17-b1-win.png). Lượt thử tiếp theo dừng khi game mất tiêu điểm. Chưa xác nhận lỗi trong game từ những lần gián đoạn này.

**Windows đạt 5/5 ở bản đối chứng** trên RTX 3050, kể cả với ngưỡng gốc 16,67 ms. Biên 5% cho phép p95 tới 17,5 ms trên Windows và 35 ms trên Web.

**Web đạt 4/5 map theo trung vị p95, tính cả sai số** khi kết hợp cấu hình đã đo với Expanded Library giữ nguyên. Xem [bảng so sánh](performance/README.md#đo-lại-bóng-đổ-trên-web) với 30 lượt thử và 6 lượt đối chứng. K17 ở mức Thấp (34,51 ms), Museum Heist ở Trung bình (33,34 ms) và Morning Grocery ở Cao (21,18 ms) vẫn có một lượt vượt ngưỡng trong ba lần đo. Ở ISG mức Cao, trung vị p95 ban đầu tăng 10,5% với một lượt 226,89 ms. Đo lại xen kẽ cho trung vị 90,76 → 75,34 ms, hai cặp nhanh hơn và một cặp chậm hơn 0,35 ms. Giữ thay đổi. Trên Intel, ISG chạy tốt nhất ở Trung bình (58,53 ms) nhưng chưa đạt 35 ms.

Trên `99b6625`, kiểm tra 428 script, 1.152 tham chiếu, Map Contract và dựng lại Expanded Library đều đạt. Bài bóng đổ kiểm tra chuyển chất lượng, đèn rọi, khôi phục sau cảnh rút lui và giữ thiết lập thư viện. K17 Sabotage đạt 86/86. Bộ tích hợp có cảnh báo ở các scene thử nhưng kết thúc `All tests passed`, mã 0. QA Flow đạt 20/20, Map Flow đạt 282/282, 48 lượt tải trong ba chu kỳ, không có cảnh báo. Đây là kết quả cục bộ.

Bản Web phát hành thử từ `99b6625` đạt 9/9 scene, PCK 224.183.188 byte, SHA-256 `d343a68490037dc535ed86638e791d157bd26f84a2c47e37df1a905b47daf108`. Đây là bản xuất cục bộ sau chỉnh sửa. Đã kiểm tra tải scene trong PCK. Chưa chơi lại toàn tuyến trên gói này. Các ảnh thử bằng phím và chuột ở trên thuộc bản phát hành ban đầu.
