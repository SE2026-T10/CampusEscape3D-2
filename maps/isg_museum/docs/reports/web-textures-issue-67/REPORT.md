# Issue #67 — Giảm dung lượng texture ISG Museum

Đối chứng với commit `3600745` sau #66. Cả hai gói dùng Godot 4.7.2 stable và preset Web. Đo byte trước nén HTTP.

| Phạm vi | Trước (byte) | Sau (byte) | Giảm (byte) |
|---|---:|---:|---:|
| `index.pck` | 582.772.584 | 529.643.948 | 53.128.636 |
| Payload quy về ISG | 516.686.676 | 463.558.509 | 53.128.167 |
| Tổng texture ISG | 463.328.104 | 410.200.188 | 53.127.916 |
| Texture khung tranh | 67.110.120 | 47.536.636 | 19.573.484 |
| Texture đèn | 36.351.328 | 27.962.720 | 8.388.608 |
| Texture nội thất | 44.740.080 | 27.962.864 | 16.777.216 |
| Texture chậu cây | 22.370.040 | 13.981.432 | 8.388.608 |

PCK giảm **50,67 MiB (9,12%)**, từ **555,78 MiB** xuống **505,11 MiB**. Các nhóm texture tính theo payload `.ctex` trong gói, gồm cả texture chưa được scene chơi tham chiếu. [TEXTURES.csv](TEXTURES.csv) liệt kê từng tệp thay đổi và tài nguyên tham chiếu. Bảng kê đầy đủ và đồ thị phụ thuộc theo đường dẫn/UID, kể cả scene nhị phân, ở `.local/issue67/inventory.csv` và `.local/issue67/dependencies.json`.

12 normal map đang được dùng đã chuyển sang giới hạn import 1024, giữ ảnh nguồn 2K, chế độ normal map và mipmap. Godot xác nhận cả 12 tài nguyên import có kích thước 1024 × 1024 và có mipmap. Mỗi payload giảm từ 5.592.484 B xuống 1.398.180 B. Mặt tranh, texture màu, vật liệu kiến trúc và các normal map ngoài nhóm đã duyệt giữ cấu hình import hiện có. Giới hạn import cũng áp dụng cho editor và Windows.

Hai ảnh roughness nguồn có cùng SHA-256. Khung đứng đã trỏ đến ảnh roughness của khung treo ở cả nguồn glTF và scene đã dựng. Trình dựng lại mesh và scene đã lưu đều đọc đúng texture chung với kênh roughness giữ nguyên. Xác minh phụ thuộc runtime rồi loại bản trùng (2.796.268 B payload) khỏi preset Web. Ảnh nguồn, ghi công, công cụ dựng và bộ lọc #66 được giữ.

### Đối chiếu hình ảnh

[Ảnh so sánh 2K và 1K](texture-comparison.jpg) chụp trong scene ISG từ hai PCK, cùng renderer Compatibility, độ phân giải 960 × 540, góc máy và ánh sáng. Mỗi cặp đặt 2K bên trái, 1K bên phải. Bốn nhóm được lấy ở góc chơi và góc gần: khung để bàn, đèn bàn, tủ trưng bày lịch sử và chậu sảnh. Phản xạ trên khung và đèn, vân/tay nắm tủ, lá và bề mặt chậu vẫn rõ trong các góc đã kiểm tra. Sáu mẫu khi lùi từ góc gần đến 2,3 m trên mỗi đạo cụ cho thấy chi tiết không mất đột ngột giữa các khoảng cách đã lấy mẫu. Bảng ảnh ở `.local/issue67/sweep-sheet.png`. Phép thử lấy mẫu không đo nhấp nháy liên tục trên nhiều GPU.

### Kiểm thử

- `tools/ci/export_web.sh` xuất thành công và nạp 9 scene từ PCK trong thư mục trống, gồm menu và 8 lựa chọn chơi.
- **Edge qua HTTP localhost mở đúng 8/8 lựa chọn từ menu**, mỗi lượt dùng phiên riêng. Đã đối chiếu vị trí xuất phát, HUD và nhãn của biến thể trong từng ảnh `final-browser-map-0.png` đến `final-browser-map-7.png`. Không thấy lỗi nạp tài nguyên trong log trình duyệt. Edge headless báo lỗi pointer lock lúc đóng lượt, như ở đợt #66.
- `apply_environment_art.gd -- --check` kiểm tra dựng lại scene. Kiểm tra material của khung đứng trực tiếp qua builder và scene đã lưu.
- `tools/ci/check_layout.py` qua 1.008 tham chiếu runtime.
- `godot --headless --fixed-fps 60 --path . res://tests/test_scene.tscn` thoát mã 0, báo `All tests passed`. Log: `.local/issue67/tests.log`.
- Fixture trên PCK cho bản thường đạt 42/42 hợp đồng và lối thoát, 31/31 phòng dịch vụ và vé, 32/32 hiện vật. Bản chỉnh map đạt 34/34, 31/31 và 31/31 tương ứng, với các assertion riêng cho bảo vệ được bỏ khỏi fixture chỉnh map.
- Gói Web, ảnh gốc, log và bằng chứng trình duyệt lưu trong `.local/issue67/`.
