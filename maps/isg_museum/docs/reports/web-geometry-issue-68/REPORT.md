# Issue #68 — Nén thuộc tính đỉnh cho vòm và lan can

Builder nén hai cụm mesh tĩnh sau khi ghép. Khi vào ISG Museum, Godot nạp mesh đã lưu trong scene. Hai cụm giữ cùng dữ liệu chỉ mục, số đỉnh và số tam giác. Cả 492 collider cùng dữ liệu navmesh khớp với mốc đối chứng.

## Đối chứng Web

Đo với Godot 4.7.2 stable, preset Web, renderer Compatibility và Edge trên Intel UHD Graphics 630 ở 1280 × 720. Mốc đối chứng là `6d5909b`. Bản chứa thay đổi mesh là `8d39b89`.

Thời gian mở map tính từ khi chọn map ở menu đã nạp đến lúc nhân vật di chuyển. Mỗi chế độ có 5 lượt hợp lệ cho mỗi bản sau làm nóng. Ba lượt đầu đo bản đối chứng trước, hai lượt sau đo bản nén trước. Ngưỡng chấp nhận là trung vị tăng tối đa 33 ms.

| Chỉ số | `6d5909b` | `8d39b89` | Chênh lệch |
|---|---:|---:|---:|
| `index.pck` trước nén HTTP | 529 668 072 byte | 525 560 268 byte | −4 107 804 byte (−3,92 MiB) |
| Trung vị mở bản chơi | 2 551,0 ms | 2 510,4 ms | −40,6 ms |
| Trung vị mở bản chỉnh map | 2 386,8 ms | 2 328,5 ms | −58,3 ms |

| Chế độ | Bản | Lượt 1 (ms) | Lượt 2 (ms) | Lượt 3 (ms) | Lượt 4 (ms) | Lượt 5 (ms) |
|---|---|---:|---:|---:|---:|---:|
| Bản chơi | Đối chứng | 2 718,1 | 2 458,3 | 2 610,5 | 2 435,9 | 2 551,0 |
| Bản chơi | Nén thuộc tính đỉnh | 2 422,7 | 2 410,2 | 2 567,5 | 2 510,4 | 2 562,1 |
| Bản chỉnh map | Đối chứng | 2 459,2 | 2 328,8 | 2 452,0 | 2 386,8 | 2 302,0 |
| Bản chỉnh map | Nén thuộc tính đỉnh | 2 379,9 | 2 321,8 | 2 303,6 | 2 328,5 | 2 576,1 |

## Ảnh đối chiếu

Mỗi ảnh đặt bản đối chứng bên trái, bản nén ở giữa và sai khác RGB phóng đại bên phải. Camera, ánh sáng và độ phân giải giữ cùng cấu hình. Sai khác tập trung ở mép cột và con tiện. Khi đối chiếu hai góc, hình dáng vòm và lan can khớp về bố cục.

![So sánh vòm sân trong trước, sau và ảnh sai khác](so-sanh-vom.png)

![So sánh lan can tầng hai trước, sau và ảnh sai khác](so-sanh-lan-can.png)

## Kiểm thử

- `apply_environment_art.gd -- --check --diagnose` xác nhận builder tái tạo được scene.
- `tools/ci/check_layout.py` kiểm tra 1.008 tham chiếu runtime thành công.
- `check_pack.gd` nạp thành công menu và 8 scene trong PCK Web bản nén.
- Hai mesh trong PCK có cờ nén, cùng dữ liệu chỉ mục và không gắn script dựng mesh lúc mở map.
