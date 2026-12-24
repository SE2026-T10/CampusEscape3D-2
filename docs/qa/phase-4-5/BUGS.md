# Theo dõi lỗi

## QA45-01 · P0 · Map Flow báo ObjectDB khi thoát

Đã sửa trong `555a882`. [CI cũ](https://github.com/SE2026-T10/CampusEscape3D-2/actions/runs/51377602787/job/158738615003) đạt 282 kiểm tra nhưng ghi cảnh báo 29 đối tượng khi thoát. Hai lần chạy cục bộ ghi 28 và 27 đối tượng. `tools/ci/run_tests.sh` trả mã 1 nếu log Map Flow có dòng bắt đầu bằng `WARNING`, vì vậy các bước đóng gói bị chặn.

Trong phép thử một chu kỳ với Godot 4.7.2 headless, tải đa luồng để lại 26 RefCounted khi thoát. Khi đổi duy nhất cách tải sang đồng bộ, cảnh báo biến mất. Kết quả này chưa xác định cơ chế bên trong engine hay chứng minh có rò rỉ tích lũy khi chơi.

`SceneTransition` dùng tải đồng bộ khi chạy headless. Bản Windows có giao diện vẫn tải đa luồng, Web tiếp tục tải đồng bộ. Giữ nguyên điều kiện CI. Ba lượt `tools/map_flow.gd` đầy đủ liên tiếp đều đạt 282/282, 48 lượt tải mỗi lần, không có lỗi hay cảnh báo. Tại menu sau vòng đầu và cuối đều có 279 node, 0 node mồ côi, 2 con trực tiếp của root.

## QA45-02 · Đã kiểm tra lại · HUD QA

Lượt đầu ghi 12 lỗi trên Expanded Library. Bổ sung khôi phục khi fixture bị pause lúc mở cửa sổ. Chạy lại đạt 1.964 kiểm tra. Thay đổi chỉ áp dụng trong công cụ kiểm thử, không thay đổi pause khi chơi.

## QA45-03 · Đã sửa cục bộ · Bài kho phụ ISG

`verify_storage.gd` đạt 34/34 nhưng một lần thoát ghi hai đối tượng ObjectDB và một tài nguyên chưa được giải phóng. Không lặp lại đều khi bật log chi tiết. Commit `b3dbfed` thay chờ một khung hình bằng hàm chung `settle_async_audio()` trước khi thoát. Ba lượt chạy thông thường sau sửa đều đạt 34/34, không còn cảnh báo. Chưa chứng minh nguyên nhân duy nhất là âm thanh. Thay đổi chỉ áp dụng cho bài kiểm thử.

## QA45-04 · Còn mở · Thời gian khung hình Web

Trên Chrome dùng ANGLE Intel Graphics, bản gốc có bốn nhiệm vụ vượt 33,33 ms ở cả ba mức. Sau [kiểm tra theo tuyến](performance/README.md), 1/5 nhiệm vụ vẫn chưa đạt. Ở ISG mức Cao, trung vị p95 ban đầu tăng 10,5% với một lượt 226,89 ms. Đo lại xen kẽ cho trung vị 90,76 → 75,34 ms, hai cặp nhanh hơn và một cặp chậm hơn 0,35 ms. Giữ thay đổi. Trên Intel, ISG chạy tốt nhất ở Trung bình (58,53 ms) nhưng chưa đạt 35 ms. Một lượt chờ mở ISG trên Web vượt giới hạn 120 giây của công cụ đo độ bền. Lượt mới với giới hạn 360 giây hoàn thành. Chưa xác định lỗi tải trong game.

<a id="qa45-05"></a>

## QA45-05 · Đã sửa cục bộ · Hội thoại che phụ đề và bảng thể lực

Ở 1280 × 720, đến quầy dịch vụ ISG sau khi nhận vé và nhấn E đến câu hỏi đầu. Khi phụ đề bước chân và cảnh báo còn hiện, [hộp thoại che chữ và góc bảng thể lực](gameplay/dialogue-before.png).

Commit `b2547ea` chừa khoảng trống cạnh bảng thể lực, dịch phụ đề lên nếu hai vùng trùng nhau và trả về vị trí cũ khi kết thúc. Xem [lúc trả lời](gameplay/dialogue-after.png) và [sau khi đóng](gameplay/dialogue-restored.png). Ảnh đầu từ bản phát hành, hai ảnh sau từ bài thử có render dùng ba dòng phụ đề mẫu. Chỉ dùng để đối chiếu bố cục.

Đã kiểm tra 24 tổ hợp độ phân giải và tỷ lệ giao diện cho mỗi dạng câu hỏi và lời thoại dài. Bài kiểm tra bố cục đạt 154/154, gồm kiểm tra hộp thoại và phụ đề nằm trong màn hình, tránh đè lên nhau, chừa chỗ cho thể lực và khôi phục khi đóng. Bài `maps/isg_museum/tools/verify_service.gd` lưu ba kiểm tra hồi quy thường xuyên. Cần kiểm tra lại trên bản xuất tiếp theo.

## QA45-06 · Cần tái hiện · Tuần tra ở lối ngang Morning Grocery

Trong năm phiên Chrome có log, một phiên có cảnh báo `CrossAisleStaff is stuck on the way to its target (patrol point 1); moving on.` Nhân viên bỏ qua điểm khi không tiến thêm trong 5 giây theo `shared/scripts/npc/guard.gd` và `shared/scripts/npc/ai/patrol_state.gd`. Chưa xác định cảnh báo ứng với lượt chơi nào trong phiên.

Đã thử riêng scene `grocery_morning.tscn` bằng Godot headless ở 60 bước/giây trong 155 giây mô phỏng, không di chuyển người chơi. Tín hiệu `patrol_point_reached` lần lượt ghi 0 → 1 → 0 → 1 → 0, không có `got_stuck`. Chưa loại trừ va chạm với nhân vật khác hoặc đường trở lại sau truy đuổi. Cần ghi vị trí nhân viên và vật cản khi tái hiện trên Web. Giữ nguyên AI và tuyến tuần tra.
