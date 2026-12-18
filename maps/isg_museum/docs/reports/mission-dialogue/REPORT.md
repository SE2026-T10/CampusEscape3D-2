# ISG Museum · Hội thoại và hồ sơ nhiệm vụ

Ngày 15/12/2026 · Godot 4.7.2 · GL Compatibility · [Dữ liệu kiểm thử](VALIDATION.json)

## Chơi thử

1. Đến gặp N0 bên cửa chính, nhấn **E** để nói chuyện và tiếp tục đến lời đáp “OK!”. Lúc đó nhiệm vụ được nhận. **Esc** trước khi đồng ý sẽ hủy cuộc nói chuyện. N0 và nhân viên chỉ diễn hoạt ảnh nói ở lượt thoại của mình.
2. Nhấn **F** để mở hoặc cất hồ sơ. **← / →** hoặc nút lật trang chuyển giữa danh sách hiện vật kèm vé và kế hoạch hành động. Ô đánh dấu cập nhật theo mục tiêu đã hoàn tất. Riêng T2 chỉ được tính sau khi giao ở điểm tập kết.
3. Qua cửa chính, rẽ phải tới phòng dịch vụ. Nhấn **E** để nói chuyện rồi chọn bằng **1–4** hoặc chuột. Bốn câu lần lượt hỏi sự kiện, người đăng ký, số vé và giờ tham dự. Mỗi câu có bốn lựa chọn được đảo vị trí.
4. Trả lời sai giữ nguyên câu hỏi. Khi cần xem lại, nhấn **Esc** rời quầy rồi **F**. Quay lại sẽ bắt đầu từ câu đầu, giữ số lần sai và số vé. Sai ba lần phải chờ 30 giây trong game. Bộ đếm tiếp tục khi rời quầy và dừng khi tạm dừng game.
5. Trả lời đúng cả bốn câu sẽ nhận vé thông hành cho cả hai cửa thang tầng 2. **V** xem lại vé sau khi rời quầy. **M** vẫn mở bản đồ đã lưu.

Mỗi lượt bốc độc lập một trong bốn hợp đồng với xác suất 25% mỗi hợp đồng. Số vé được bốc riêng trong khoảng 1000–9999 và giữ đến hết lượt. Bảng nhiệm vụ cố định, bảng tên trên quầy, áp phích sự kiện và tương tác tương ứng đã được gỡ. Bản đồ tường vẫn dùng được.

## Ảnh Godot

| Cảnh | 1280 × 720 | 1920 × 1080 |
|---|---|---|
| Nhận nhiệm vụ | [N0](images/n0-720.png) · [Lời đáp](images/reply-720.png) | [N0](images/n0-1080.png) |
| Hồ sơ | [Hiện vật và vé](images/dossier-720.png) · [Kế hoạch](images/plan-720.png) | |
| Xác thực | [Tiếp đón](images/reception-720.png) · [Câu đầu](images/quiz-720.png) · [Số vé](images/number-720.png) | [Câu đầu](images/quiz-1080.png) |
| Kết quả | [Chờ 30 giây](images/blocked-720.png) · [Cấp vé](images/granted-720.png) · [Dấu xác thực và ô tích](images/stamp-720.png) · [Vé tầng 2](images/ticket-720.png) | |

Công cụ chụp cố định hợp đồng 04, tạm dừng bảo vệ, mô phỏng hết thời gian chờ và hoàn thành mục tiêu H2 để ghi hình các trạng thái. Bài `verify_service` kiểm riêng bộ đếm qua các khung hình, gồm cả lúc tạm dừng.

## Kết quả kiểm thử

| Bộ kiểm tra | Godot trên Windows | Trình duyệt với gói kiểm thử |
|---|---:|---:|
| verify_contract | 49/49 | — |
| verify_contract_variants | 75/75 | 75/75 |
| verify_service | 41/41 | 41/41 |
| verify_npc_visuals | 67/67 | — |
| verify_editing_mode | 77/77 | 77/77 |
| verify_blockout | 118/118 | — |
| **Tổng** | **427/427** | **193/193** |

- Runner tích hợp `res://tests/test_scene.tscn` báo `All tests passed`. Kiểm tra dựng lại môi trường đạt 9 scene. Đã cập nhật bài kiểm tra chỉnh map để mở cửa thang A bằng tương tác trước khi đi qua.
- 10.000 lần bốc ở Windows cho kết quả 2.485 / 2.519 / 2.464 / 2.532. Kiểm tra có cả trường hợp bốc trùng liên tiếp.
- Godot 4.7.2 xuất gói dữ liệu Web **180.989.524 byte** bằng `--export-pack Web`. `tools/ci/check_pack.gd` chạy từ thư mục trống và xác nhận 9 scene, không lẫn tệp phát triển. Máy thiếu template xuất Web nên đã dùng lại HTML, JS và WASM cùng bản 4.7.2 từ bản dựng trước, cập nhật kích thước PCK trong HTML.
- Edge qua HTTP mở được [ISG thường](images/web-normal.png) và [ISG chỉnh map](images/web-editing.png) từ menu trong hai phiên riêng. Không có lỗi thiếu tài nguyên. Ba bộ kiểm thử trình duyệt dùng một bản sao PCK riêng, bổ sung mã kiểm thử, giữ nguyên nội dung 1.212 mục của gói gốc và tắt vòng lặp vẽ. Các bước này kiểm tra logic tự động, chưa xác nhận toàn bộ thao tác chuột bằng tay trên Web.

## Lưu ý khi kiểm tra lại

Edge tự động có ghi `WrongDocumentError` khi khóa con trỏ, cũng từng xuất hiện trong [đợt trước](../web-geometry-issue-68/REPORT.md). Khi thoát, hai lượt kiểm thử Web có thông báo về bộ cấp phát và lượt dịch vụ báo 22 tài nguyên còn dùng. Các lượt đều trả mã 0. Godot chạy trong môi trường hạn chế cũng báo không đọc được kho chứng chỉ gốc của Windows.

Kiểm tra tĩnh 1.211 tệp phát hiện một ID `BoxMesh_wall_2` lặp tại dòng 64 và 103 của `maps/museum/scenes/museum_heist.tscn`. Đây là map khác. Đợt này giữ nguyên tệp đó.

## Chạy lại từ thư mục gốc

```powershell
$engine = ".local/godot/Godot_v4.7.2-stable_win64_console.exe"
$tools = "res://maps/isg_museum/tools"
& $engine --headless --path . --script "$tools/apply_environment_art.gd" -- --check
foreach ($suite in "contract", "contract_variants", "service", "npc_visuals", "editing_mode", "blockout") {
    & $engine --headless --path . --script "$tools/verify_$suite.gd"
    if ($LASTEXITCODE -ne 0) { throw $suite }
}
& $engine --headless --path . res://tests/test_scene.tscn
foreach ($size in "1280x720", "1920x1080") {
    & $engine --path . --resolution $size --script "$tools/capture_contract_revision.gd" -- --contract-04
}
```

Ảnh gốc ở cả hai độ phân giải, bản dựng và log nằm trong `.local/venetian-night-v2/dialogue/` trên máy kiểm thử.
