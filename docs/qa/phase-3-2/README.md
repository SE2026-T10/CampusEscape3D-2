# Giai đoạn 3.2 — Thời gian và số lần bị bắt

Thời gian bắt đầu khi vào map và cộng dồn sau hồi sinh. Đồng hồ tạm dừng trong menu tạm dừng và màn chờ hồi sinh. Lượt mới bắt đầu từ 0 giây và 0 lần bị bắt. K17 ghi thời gian tại lúc rút lui thành công để loại trừ hoạt cảnh kết thúc.

Museum Heist tính cả thời gian chuẩn bị, kể cả lúc mở lại cửa sau khi hồi sinh. Bộ kiểm thử Museum Heist xác nhận đồng hồ dừng trong lúc chờ hồi sinh, thời gian tích lũy được giữ qua hai lần bị bắt, và thông báo bắt trùng chỉ cộng một lượt. ISG Museum dùng cùng định dạng kết quả MM:SS với các map khác.

## Kết quả kiểm thử Godot 4.7.2

- Game Flow và Museum Heist chạy riêng, 0 lỗi kiểm thử.
- ISG Contract đạt 134 kiểm tra, 0 lỗi, gồm ba lần hồi sinh trong cùng lượt.
- Morning Grocery và K17 Mission chạy riêng, 0 lỗi. K17 Mission đạt 133 kiểm tra.
- Godot headless báo không đọc được kho chứng chỉ Windows. Bộ chạy riêng Museum Heist và Game Flow cũng báo còn tài nguyên khi thoát, sau khi đã báo 0 lỗi kiểm thử.
- Map Flow đạt 282 kiểm tra qua 48 lượt tải map.
