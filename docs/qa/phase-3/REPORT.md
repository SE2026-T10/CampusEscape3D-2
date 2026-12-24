# Giai đoạn 3

## Lightmap K17

| Gói | Đối chứng (byte) | Sau khi loại lightmap cũ (byte) | Giảm (byte) |
| --- | ---: | ---: | ---: |
| Web | 286.166.656 | 268.062.180 | 18.104.476 |
| Windows | 286.166.656 | 268.062.180 | 18.104.476 |

Hai preset loại sáu tệp nguồn thuộc các lightmap gốc, v3 và v4. Scene vẫn dùng v6. Cả hai PCK đã tải đủ chín scene bằng check_pack.gd từ thư mục trống. Bản đo này ghi riêng thay đổi preset với Godot 4.7.2. Log thô ở .local/phase-3/.

## Giao diện

- Museum Heist chỉnh điểm xuất hiện, biển chào và bảng chỉ đường. Các kiểm tra cục bộ đã bao phủ 8 bố cục lúc xuất hiện và 32 bố cục cảnh báo.
- HUD chung đặt thanh phát hiện dưới nội dung cảnh báo khi văn bản xuống dòng. Bộ kiểm tra HUD đạt 494/494.

## Phạm vi còn mở

Bản đo PCK ở trên chỉ đo phần loại lightmap. Dùng chung texture hai bảo tàng, benchmark hiệu năng toàn tuyến và nghiệm thu bản phát hành sau khi tích hợp đủ năm map vẫn cần kết quả riêng.

- Expanded Library đồng bộ chỉ dẫn cửa cuốn với trạng thái thực, thu gọn ghi chú và bổ sung 51 bản dịch. Kiểm tra nguồn dựng đạt. Ba đường thoát tự động đã đạt khi tắt lính.
- K17 kiểm tra 640 điều kiện chính và 60 bố cục có render. Tuyến bảo trì có lính hoàn thành sạch, còn 60,73 giây. Hai lượt qua sân bị bắt khi hết thể lực. Lượt phá hoại thắng với 40,28 giây còn lại, nhưng lính phát hiện Guard1 nên tiêu chí lén lút không đạt.
- ISG kiểm tra 424 điều kiện nhiệm vụ, quầy dịch vụ, vật phẩm và reset. Tuyến benchmark xác nhận có đi cầu thang, mang và giao tranh T2, cùng đoạn truy đuổi. Chưa có số đo khung hình toàn tuyến từ lượt headless này.
- Morning Grocery thử gom 45 tấm trần thành 9 dải. Năm ảnh ở cùng góc 1280 × 720 giống khớp từng byte. Draw calls giảm ở bốn góc lần lượt 26, 16, 18 và 8, góc còn lại giữ nguyên.

## Tủ trưng bày hai bảo tàng

Hai bản xuất sau hợp nhất đều có 265.255.144 byte (252,97 MiB) và đạt 9/9 scene trong kiểm tra PCK. Riêng ba ảnh import dùng chung giảm 2.796.412 byte mỗi gói. Các cấu hình import khác biệt được giữ riêng. Dung lượng còn cao hơn mục tiêu 210 MiB khoảng 42,97 MiB.

Kiểm tra cấu trúc đạt 1.145 tham chiếu. Xem .local/phase-3/ để lấy log, gói đối chứng và ảnh kiểm thử theo map.

## Gói sau khi giảm node Expanded Library

| Hạng mục | Kết quả |
| --- | ---: |
| PCK Windows và Web, mỗi gói | 264.159.800 byte (251,92 MiB) |
| Giảm so với đối chứng | 22.006.856 byte (20,99 MiB) |
| Tải scene từ PCK Windows | 9/9 |
| Tải scene từ PCK Web | 9/9 |

Builder đã loại 12.773 node trang trí trống, giữ nguyên mesh, material và các marker dùng trong bài kiểm tra. Trong thử nghiệm headless riêng phần mở rộng, trung vị tải scene nhị phân giảm từ 277,1 xuống 142,0 ms. Đây là số đo tải dữ liệu riêng của phần mở rộng. Chưa xác nhận benchmark toàn tuyến có render và còn cách mục tiêu 210 MiB 41,92 MiB.

## Kiểm tra bản phát hành

Bản cuối mở được 5/5 nhiệm vụ từ menu Windows và Chrome qua HTTP. Hai lượt Windows cần thử lại sau timeout khi nhiều tiến trình chạy đồng thời. Chrome có ảnh xác nhận từng nhiệm vụ và không ghi lỗi JavaScript trong lượt hoàn tất. Map Flow đạt 282/282 với 48 lượt tải. Bộ test tích hợp dài được chạy trong lúc các thay đổi đang được hoàn thiện. Dùng bài kiểm tra riêng đã ghi ở trên để đối chiếu các thay đổi cuối, và chạy lại bộ tích hợp từ một mốc cố định trước khi duyệt phát hành.
