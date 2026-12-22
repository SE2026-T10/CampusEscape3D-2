# Giai đoạn 2.4 — HUD lén lút cho 5 nhiệm vụ

## Thay đổi khi chơi

- Hình quạt trên sàn thể hiện hướng nhìn của bảo vệ. Xanh lá khi tuần tra, vàng khi nghi ngờ hoặc kiểm tra, đỏ khi truy đuổi. Nếu tường che lính thì hình quạt của lính đó cũng ẩn. Hình quạt lấy mẫu địa hình và vật cản nên đường biên là xấp xỉ. AI vẫn dùng phép kiểm tra tầm nhìn riêng.
- Một thanh ở giữa phía trên hiển thị mức phát hiện cao nhất của các lính đang quan sát. Khi truy đuổi, thanh đầy và có chỉ dẫn tìm chỗ nấp. Khi an toàn, khu vực này để trống. Báo động và cảnh báo camera tiếp tục dùng tín hiệu của từng map.
- Bỏ chữ, biểu tượng và thanh riêng trên đầu lính. Giữ dấu nhiệm vụ của đồng đội ISG và phản ứng của khách mua hàng. Tắt mặc định các hình hỗ trợ gỡ lỗi, kể cả vòng âm thanh. Có thể bật lại bằng F3 ở bản phát triển.
- Góc trái dưới hiển thị tư thế, độ ồn và thể lực. Có tối đa ba dòng phụ đề âm thanh khi bật trong cài đặt. Mỗi map giữ giao diện nhiệm vụ, bản đồ và túi đồ riêng.
- Cả năm nhiệm vụ dùng 100 điểm thể lực. Chạy liên tục tiêu hao 20 điểm/giây. Sau 1 giây nghỉ, người chơi hồi 15 điểm/giây. Khi cạn cần thả Shift và hồi đủ 15 điểm để chạy lại. ISG vẫn cấm chạy khi mang T2. Di chuyển bằng thiết bị ở K17 không tiêu hao thể lực chạy bộ.

## Ảnh Godot 1280 × 720

Các ảnh dùng cùng vị trí trong từng map. Kịch bản đặt lính, hướng camera và mức phát hiện 0, 48, 100 để so sánh giao diện. Kịch bản tạm dừng xử lý cải trang của K17 khi chụp. Kiểm thử đường thoát K17 chạy riêng với AI hoạt động.

| Nhiệm vụ | Tuần tra | Nghi ngờ | Truy đuổi |
|---|---|---|---|
| Expanded Library | [Xanh](images/expanded_library-patrol.png) | [Vàng](images/expanded_library-investigate.png) | [Đỏ](images/expanded_library-chase.png) |
| K17 | [Xanh](images/intelligence_k17-patrol.png) | [Vàng](images/intelligence_k17-investigate.png) | [Đỏ](images/intelligence_k17-chase.png) |
| ISG Museum | [Xanh](images/isg_museum-patrol.png) | [Vàng](images/isg_museum-investigate.png) | [Đỏ](images/isg_museum-chase.png) |
| Museum Heist | [Xanh](images/museum-patrol.png) | [Vàng](images/museum-investigate.png) | [Đỏ](images/museum-chase.png) |
| Morning Grocery | [Xanh](images/grocery_morning-patrol.png) | [Vàng](images/grocery_morning-investigate.png) | [Đỏ](images/grocery_morning-chase.png) |

## Kiểm tra

| Phạm vi | Kết quả |
|---|---|
| Runner tích hợp của dự án | `All tests passed` trên bản triển khai HUD trước khi tinh chỉnh bố cục, phụ đề, lịch lấy mẫu và lời nhắc chuột. Đã chạy lại các kiểm tra chuyên biệt bên dưới sau khi tinh chỉnh. |
| HUD có render | 489/489 kiểm tra đạt. Bao gồm màu quạt, mức cảnh báo, cạn và hồi thể lực, 15 ảnh, khu vực hiển thị và giao nhau với các bảng nhiệm vụ, trạng thái và ô đồ. Kiểm tra ở 1280 × 720 và 1920 × 1080 với tỷ lệ 90%, 100%, 110%, 125%. |
| ISG Museum | 55/55 kiểm tra hiển thị lính, 73/73 kiểm tra phòng nhân viên và 83/83 kiểm tra mang tranh. Đã thử cửa đóng, mở, vùng nấp của G3, truy đuổi và bắt khi mang T2. |
| Morning Grocery | Khả năng quan sát của nhân viên bật sau khi lấy món đầu, khách mua hàng không có quạt lính. |
| Museum Heist | Ẩn HUD lén lút trong lúc chuẩn bị và hiện sau khi mở cửa bắt đầu. |
| PCK Web và Windows | Godot 4.7.2, bản release. Mỗi PCK toàn game có **286.154.992 byte (272,90 MiB)**. Cả hai tải đủ 9 scene theo `check_pack.gd` và loại tệp phát triển. |

Các lượt headless trong môi trường giới hạn quyền ghi nhận thông báo không đọc được kho chứng chỉ gốc Windows. Các bài kiểm tra này dùng dữ liệu cục bộ.

Cả 5/5 map đều mở được từ menu trên Windows và Web, không ghi nhận lỗi trong log Windows hoặc console trình duyệt. Lời nhắc chuột trên Web đã chuyển xuống dưới biển chào của Museum Heist và Morning Grocery. Với Windows, mở lại game cho từng map, kiểm tra cảnh đã tải bằng log của bản phát hành và xác nhận tiến trình thoát bình thường. Web chạy trên Chrome headless qua HTTP cục bộ ở 1280 × 720, mỗi lần mở một tab mới và chọn từ menu. Kiểm tra ảnh đầu màn và lỗi console. Phạm vi trên hai bản phát hành là khởi động và vào map. Các bài mô phỏng trạng thái và đi hết tuyến chạy bằng Godot.

## Chạy thử K17

- Bản không lính hoàn tất cả hai đường rút trong giới hạn 120 giây. Đường sân còn 70,6 giây và đường bảo trì còn 57,5 giây.
- Bản có lính hoàn tất đường bảo trì qua 137 điểm, còn 60,7 giây, 0 lần bị bắt, 0 lần kích hoạt cảm biến.
- Với đường sân, chạy thẳng và đi vòng theo hai tuyến định sẵn đều có thể bị tiếp viện bắt. Khi đi qua cánh phía đông và làm nhiệm vụ phá hoại (`--route=courtyard --sabotage`), game ghi nhận thắng, còn 40,3 giây và 0 lần bị bắt. Lính phát hiện người bị hạ nên kịch bản tự động báo trượt tiêu chí lén lút. Đổi người bị hạ sang Guard2 cũng có thể khiến lộ trình tự động kẹt trước khi lấy hồ sơ.
- Một lượt phụ dùng bản sao cục bộ của kịch bản, đổi điểm giấu Guard1 từ `(-41, 0, 35)` sang `(-41, 0, 33.25)`. Game vẫn thắng và vẫn ghi nhận `BODY_FOUND_Guard1`. Không thay đổi đường tuần tra, tiếp viện, điều kiện thắng hay bài kiểm tra gốc để bỏ qua tình huống này. Chưa có đối chứng kết luận thể lực là nguyên nhân.

## Chi phí hiển thị

Hình quạt được cập nhật khoảng 10 lần/giây mỗi lính. Các lính chia nhau thời điểm cập nhật và dùng lại đối tượng truy vấn vật lý. Kiểm tra lính có bị che và cập nhật màu chạy mỗi nhịp vật lý.

Đo bằng Godot GL Compatibility trên RTX 3050 Laptop 6 GB ở 1280 × 720, tắt VSync, mô phỏng cố định 60 Hz. Ba lính cùng hiện hình quạt. Chờ 30 nhịp làm nóng rồi đo 90 khoảng thời gian giữa các khung hình bằng đồng hồ thực. Đơn vị trong bảng là mili giây.

| Map | Trung vị | p95 | Trung vị khi có tải nền | p95 khi có tải nền |
|---|---:|---:|---:|---:|
| Expanded Library | 7,14 | 8,61 | 23,56 | 35,91 |
| K17 | 6,51 | 8,94 | 19,88 | 32,06 |
| ISG Museum | 8,64 | 14,36 | 25,47 | 51,87 |
| Museum Heist | 5,67 | 7,95 | 19,28 | 25,55 |
| Morning Grocery | 6,63 | 7,70 | 18,09 | 24,25 |

Cặp cột đầu đo khi chạy riêng. Lượt kiểm tra ảnh sau cùng trùng thời gian với các tác vụ xuất và kiểm tra game, nên ghi riêng ở hai cột cuối. Hai lượt dùng cùng mã vẽ hình quạt. Ở lượt sau kịch bản K17 tạm dừng kiểm tra cải trang để giữ trạng thái nhiệm vụ nhất quán. Kết quả phản ánh toàn bộ khung hình trên máy thử. Chưa tách chi phí riêng của HUD hoặc đo FPS trên trình duyệt.

## Cách kiểm tra lại

Chạy từ thư mục gốc với Godot 4.7.2. Đặt đầu ra tạm trong `.local/phase-2-4/`.

```powershell
godot --headless --path . --fixed-fps 60 res://tests/test_scene.tscn
godot --headless --path . --fixed-fps 60 --script res://tools/qa_stealth_hud.gd
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --disable-vsync --fixed-fps 60 --audio-driver Dummy --script res://tools/qa_stealth_hud.gd -- --images=res://.local/phase-2-4/images --benchmark
godot --headless --path . --fixed-fps 60 --script res://maps/isg_museum/tools/verify_guard_visuals.gd
godot --headless --path . --fixed-fps 60 --script res://maps/isg_museum/tools/verify_staff_room.gd
godot --headless --path . --fixed-fps 60 --script res://maps/isg_museum/tools/verify_carry.gd
godot --headless --path . --fixed-fps 60 --script res://maps/intelligence/tools/playthrough_k17.gd -- --sprint-exfil --background
godot --headless --path . --fixed-fps 60 --max-fps 600 --script res://maps/intelligence/tools/playthrough_k17.gd -- --live-guards --crouch --prepare --camera-off --radio --wait-radio --sprint-exfil --watch-patrol --utilities-north --route=maintenance
```

Để kiểm tra gói phát hành, tạo hai thư mục đầu ra, xuất preset Web và Windows Desktop rồi chạy `tools/ci/check_pack.gd` từ một thư mục trống, truyền từng PCK bằng `--main-pack`. Kiểm tra menu bằng cách mở lại game cho từng lựa chọn. Xem console, đợi map lên hình và đối chiếu HUD với giai đoạn bắt đầu của nhiệm vụ.
