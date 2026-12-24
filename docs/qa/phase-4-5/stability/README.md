# Kiểm tra vòng đời

Đã chạy 25 chu kỳ trên mỗi nền tảng, cùng thứ tự Expanded Library, K17, ISG Museum, Museum Heist và Morning Grocery, lặp năm lần. Xem [số liệu theo từng chu kỳ](cycles.csv).

Bản QA dùng mã game của `555a882`, có thêm công cụ theo dõi. Mỗi vòng chọn nhiệm vụ từ menu, kiểm tra bảo vệ tồn tại, mở cửa xuất phát nếu cần, gọi `StealthDirector._catch()` hai lần liên tiếp với cùng bảo vệ và yêu cầu bộ đếm tăng đúng một. Chờ game tự hồi sinh, kiểm tra thời gian chơi không lùi, xác nhận chơi lại, kiểm tra bộ đếm về 0, xác nhận về menu và kiểm tra hết người chơi, bảo vệ và GameFlow. Kịch bản kiểm tra xử lý bắt và khôi phục, không đo khả năng phát hiện của AI.

Hai lần thử đầu bị loại. Trên Windows công cụ chưa xác nhận hộp thoại chơi lại. Trên Chrome nền khóa chuột bị từ chối. Đợt chạy lại dùng đầy đủ nút xác nhận, nhấp nút bắt đầu trong Chrome headless có GPU. Công cụ đếm node là một autoload bổ sung.

## Sau mỗi vòng đủ năm nhiệm vụ

Lấy mẫu khi trở về menu từ Morning Grocery. Bộ nhớ riêng trên Windows đo tiến trình game. Trên Web đo Chrome và các tiến trình con trực tiếp của phiên QA, bao gồm chi phí trình duyệt. Cột video lấy từ bộ đếm Godot. Hai phép đo có phạm vi khác nhau.

| Nền tảng | Vòng | Node | Đối tượng | Resource | Video MiB | Bộ nhớ riêng MiB |
|---|---:|---:|---:|---:|---:|---:|
| win | 1 | 280 | 2849 | 344 | 340.0 | 1519.4 |
| win | 2 | 280 | 2849 | 344 | 340.0 | 1543.6 |
| win | 3 | 280 | 2849 | 344 | 340.0 | 1563.9 |
| win | 4 | 280 | 2851 | 344 | 340.1 | 1558.9 |
| win | 5 | 280 | 2851 | 344 | 340.1 | 1569.2 |
| web | 1 | 264 | 2707 | 344 | 361.3 | 2038.0 |
| web | 2 | 264 | 2711 | 344 | 361.6 | 2078.6 |
| web | 3 | 264 | 2711 | 344 | 361.6 | 2149.3 |
| web | 4 | 264 | 2711 | 344 | 361.6 | 2184.9 |
| web | 5 | 264 | 2711 | 344 | 361.6 | 2125.3 |

Sau vòng đầu, bộ nhớ riêng tăng 49,8 MiB trên Windows và 87,3 MiB trên Web tính đến vòng cuối. Số node và resource ở menu không đổi. Có biến động và giảm giữa các vòng. Năm vòng chưa đủ để khẳng định không còn rò rỉ.

## Chạy liên tục tại điểm xuất phát ISG Museum

Mỗi nền tảng chạy riêng, một người chơi đứng yên, chín bảo vệ hoạt động. Lấy [mẫu theo phút](soak.csv) bằng đồng hồ game, ghi kèm thời gian thực. Lần mở Web đầu vượt giới hạn chờ 120 giây của công cụ. Tăng thời gian chờ thử nghiệm lên 360 giây và chạy mới, bắt đầu tính sau khi tải xong. Cần theo dõi thêm thời gian tải lần đầu. Các lượt này đo độ bền của scene, chưa kiểm tra hoạt động liên tục trên cả tuyến.

| Nền tảng | Giây chơi | Giây thực | Node | Resource đầu → cuối | Video MiB đầu → cuối |
|---|---:|---:|---:|---:|---:|
| win | 1800.2 | 1800.2 | 4577 → 4577 | 2139 → 2142 | 138.3 → 138.6 |
| web | 1801.8 | 2017.2 | 4562 → 4562 | 2141 → 2142 | 160.0 → 160.3 |
