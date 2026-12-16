# Dọn texture đóng gói của ISG Museum

Đối chứng commit `6263f5b`. Hai lần đo dùng Godot 4.7.2 và preset Windows Desktop hoặc Web tương ứng. Số liệu tính theo byte trong PCK, trước khi nén ZIP hay HTTP.

| Chỉ số | Trước | Sau | Giảm |
|---|---:|---:|---:|
| Windows PCK | 275.387.220 | 174.654.452 | 100.732.768 |
| Web PCK | 180.888.060 | 170.022.864 | 10.865.196 |
| Texture ISG trên Windows | 106.303.060 | 76.066.452 | 30.236.608 |
| Texture ISG trên Web | 86.029.180 | 76.066.452 | 9.962.728 |

Windows giảm 96,07 MiB, gồm 28,84 MiB texture và 67,23 MiB dữ liệu khác, chủ yếu là model cây và các scene dẫn xuất. Web giảm 10,36 MiB, gồm 9,50 MiB texture và 0,86 MiB dữ liệu khác. Cả hai PCK còn 115 texture ISG. SHA-256 của toàn bộ texture giữ lại trùng với gói đối chứng.

## Thay đổi và bằng chứng

- Kiểm tra phụ thuộc đệ quy từ menu và đủ tám lựa chọn bằng Godot, gồm hai chế độ ISG. Rà thêm tham chiếu tải động và manifest. Giữ ảnh roughness dùng chung của khung treo.
- Loại các gói tài nguyên riêng của cây lớn và LOD, dương xỉ, chậu cây, kệ gỗ phòng Lịch sử, đèn công nghiệp chưa dùng và bản roughness dư. Giữ các tệp nguồn và giấy phép trong repo.
- Bỏ máy cassette và khung ảnh khỏi cấu hình dựng bàn nhân viên, dựng lại scene và bỏ thao tác ẩn hai node khi chạy. Đèn bàn, ghi chú và tương tác phòng nhân viên vẫn có trong scene.
- [TEXTURES.csv](TEXTURES.csv) ghi 153 đường dẫn texture, kích thước trước và sau theo preset, các scene phụ thuộc trước thay đổi và quyết định cho từng mục. Build và log ở `.local/isg-texture-cleanup/`.

## Kiểm tra

- Hai PCK tải được đủ chín scene bằng `tools/ci/check_pack.gd` từ thư mục trống.
- Kiểm tra dựng lại môi trường đạt. Kiểm tra truy đuổi 21/21, hiện vật 32/32, chế độ chỉnh map 79/79 và phòng nhân viên 73/73.
- Bài kiểm tra môi trường đạt 149/150. Phép so collider với snapshot v1 vẫn tính hai vùng kích hoạt chai đã bỏ, sai lệch đã có ở mốc đối chứng.
- Đối chiếu hình ảnh ở mức phụ thuộc và SHA-256 của texture giữ lại. Chưa chụp ảnh so sánh trực quan hoặc đo FPS.
- Bài hợp đồng đạt 66/66 sau khi chạy lại trên scene đã lưu.
- Bộ kiểm thử toàn repo kết thúc với một lỗi kích thước ô navmesh của Expanded Library, trùng lỗi ở lượt đối chứng. ISG tải và khởi động lại được từ menu. Xem `.local/isg-audit-integration.log`.
