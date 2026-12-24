# Giai đoạn 4.4 · Độ khó ước lượng

Mức tham khảo cho lần đầu khám phá. Theo yêu cầu rút ngắn, dừng các lượt đang chạy và dùng nhận xét định tính khi thiếu mẫu. [13 lượt đủ điều kiện](runs.csv) áp dụng [quy trình ban đầu](protocol.md). Hai lượt bị gián đoạn do tạm dừng m3, i3 bị loại. Bot quan sát ảnh từng bước nên phản ứng với truy đuổi chậm hơn người chơi liên tục. Số lần đuổi tính theo chuyển trạng thái quan sát được, có thể bỏ sót khi bắt ngay.

| Nhiệm vụ và ảnh | Mức | Căn cứ và đề xuất |
|---|---|---|
| [Expanded Library](images/expanded_library.png) | 3/5 | Tin cậy thấp nhất. Lượt l1 chỉ xem 5,5 giây đầu và đạt 1/8. Định hướng ban đầu 2/5, tăng một mức ước lượng do chuỗi câu đố và nhiều tầng. Kiểm tra thêm chỉ dẫn sau kệ. |
| [Morning Grocery](images/grocery_morning.png) | 4/5 | 71,55 điểm, thắng g2 và g3, ba lượt hết giờ. Làm rõ hướng ra và dấu vật phẩm bị kệ che. |
| [Museum Heist](images/museum.png) | 4/5 | 73,99 điểm, thắng m1 và m6, ba lượt hết giờ. Rà vùng kích hoạt bước 1 khi đi trái và bước 4 khi đi thẳng ra cửa với thẻ. |
| [K17](images/intelligence_k17.png) | 5/5 | Ước lượng. k1 hết giờ, cao nhất 4/8. k2 và k3 dừng sớm ở khoảng 233 và 105 giây, cao nhất 3/8 và 1/8. Rà mốc vào cơ sở khi đi vòng và vị trí dấu tương tác bàn trực. |
| [ISG Museum](images/isg_museum.png) | 5/5 | Ước lượng. i1 và i2 hết giờ, i4 dừng sớm sau 1.145 giây. Tối đa 1/3 cùng lúc. Nên nhắc rõ cần xác thực lại vé sau khi bị bắt. |

Map Flow đạt 282 kiểm tra, QA Flow đạt 20. Runner tích hợp và kiểm tra PCK Windows/Web đều đạt trước khi điền mức cuối. Map Flow còn cảnh báo ObjectDB khi thoát và môi trường headless báo lỗi đọc kho chứng chỉ. Ảnh chụp từ Godot 1280 × 720 sau khi điền mức.
