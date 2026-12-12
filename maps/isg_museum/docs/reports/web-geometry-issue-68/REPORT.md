# Issue #68 — Giảm dung lượng hình học ISG Museum

Mốc đối chứng là commit `6d5909b` sau #67. Cả hai gói dùng Godot 4.7.2 stable, preset Web và số đo trước nén HTTP.

| Phạm vi | Trước (byte) | Sau (byte) | Giảm (byte) |
|---|---:|---:|---:|
| Scene nguồn `museum_geometry.tscn` | 41.747.275 | 21.818.439 | 19.928.836 |
| Scene `museum_geometry.scn` trong PCK | 30.986.639 | 16.037.469 | 14.949.170 |
| Payload quy về ISG | 463.558.509 | 448.610.157 | 14.948.352 |
| `index.pck` | 529.643.948 | 514.695.868 | 14.948.080 |

PCK giảm **14,26 MiB (2,82%)** từ **505,11 MiB** xuống **490,85 MiB**. So với mốc sạch trước #66 ở **621,73 MiB**, tổng mức giảm sau ba đợt là **130,88 MiB**.

### Kiểm kê

| Nhóm trong scene | Mesh độc nhất trước → sau | Node mesh trước → sau | Đỉnh ArrayMesh đã lưu trước → sau | Tam giác ArrayMesh đã lưu trước → sau | Surface có LOD / mesh có shadow, trước → sau |
|---|---:|---:|---:|---:|---:|
| Vòm và cột | 92 → 92 | 131 → 131 | 156.818 → 51.596 | 109.896 → 20.040 | 1 / 1 → 2 / 2 |
| Lan can | 226 → 225 | 241 → 241 | 161.799 → 14.487 | 170.940 → 12.540 | 1 / 1 → 1 / 1 |
| Cây 3 LOD | 3 → 3 | 6 → 6 | 149.498 → 149.498 | 57.393 → 57.393 | 0 / 0 → 0 / 0 |
| Đạo cụ và kết cấu khác | 448 → 448 | 494 → 494 | 235.224 → 235.224 | 166.225 → 166.225 | 38 / 36 → 38 / 36 |

Số liệu gồm mesh lưu trong scene, kể cả nguồn bị ẩn, và tính vertex/tam giác theo các ArrayMesh độc nhất trong từng nhóm. Cây dùng ba mesh riêng làm các mức LOD nên cột surface LOD của chúng bằng 0. Phần tăng một LOD và shadow mesh ở nhóm vòm thuộc mesh cột dùng chung được lưu trong scene; batch tĩnh được dựng ở runtime theo cách cũ.

Hai batch lớn đã có chỉ mục. Lập lại chỉ mục không giảm payload của chúng. Thử MultiMesh giảm dung lượng nhưng thời gian khung hình ở góc vòm/lan can xấu đi. Bản giữ lại lưu một mesh nguồn cho từng nhóm và **40 transform cột / 16 transform cụm con tiện**, rồi dựng một batch tĩnh cho mỗi nhóm khi nạp map. Số tam giác dựng lại vẫn là **92.160 / 158.400**. Trình dựng và editor lưu mesh nguồn và danh sách transform. Batch đã ghép chỉ tồn tại trong bộ nhớ.

Giữ nguyên LOD cây, dữ liệu bóng đạo cụ và phép xử lý khe vòm. So sánh theo đường dẫn thấy **492/492 collider trùng khớp** về shape, transform, layer, mask và trạng thái bật. Gồm 411 box, 41 cylinder và 40 concave với tổng 6.000 tam giác lõm. Collider lõm đóng các mảng trên vòm và phục vụ ray che khuất, nên giữ nguyên. Navmesh không đổi. Bảng theo từng collider và batch lưu trong `.local/issue68/{before,after}/geometry.json`.

### Hình ảnh và kiểm thử

[Ảnh đối chiếu](geometry-comparison.jpg) chụp ba góc vòm, lan can tầng 2 và cây ở 960 × 540 bằng Compatibility. Cùng góc máy và ánh sáng, trước bên trái, sau bên phải. Giữa hai ảnh cùng góc, dưới 0,006% pixel khác giá trị RGB trong mỗi cặp, và dưới 0,001% pixel khác quá 8 trên một kênh RGB.

Benchmark render thật trên RTX 3050 Laptop, Compatibility 960 × 540, tắt VSync. Thứ tự trước–sau–sau–trước, mỗi lần mở thực hiện ba lượt 150 khung mỗi góc sau làm nóng. Bảng lấy trung vị của sáu phép đo cho mỗi cột.

| Góc | Median ms trước → sau | p95 ms trước → sau | Draw calls trước/sau | Primitive trước/sau |
|---|---:|---:|---:|---:|
| Vòm | 2,480 → 2,605 | 3,328 → 3,956 | 1.076 / 1.076 | 1.774.226 / 1.774.226 |
| Lan can | 2,819 → 2,814 | 6,533 → 5,500 | 1.316 / 1.316 | 2.004.483 / 2.004.483 |
| Cây | 2,013 → 1,809 | 3,475 → 2,643 | 651 / 651 | 1.366.704 / 1.366.704 |

Đây là số đo cục bộ, không phải cam kết FPS trên Web. Khối lượng gửi tới renderer giống nhau ở cả ba góc. Thời gian ở góc vòm tăng nhẹ trong trung vị, nằm trong khoảng dao động của các lượt chạy. Thời gian nạp scene và chạy `_ready` là 1,10–1,24 s trước và 1,26–1,46 s sau trên hai lượt đo. Batch tĩnh giảm dữ liệu tải xuống với chi phí ghép mesh khi mở map. Số đo thô nằm trong `.local/issue68/{before-1,after-1,after-2,before-2}/`.

- `apply_environment_art.gd -- --check --diagnose` xác nhận đầu ra tái tạo được. Bộ kiểm courtyard đạt 47/47, gồm kiểm số tam giác dựng lại và việc không lưu batch phát sinh khi editor save.
- Bản Web cuối xuất thành công. `check_pack.gd` nạp 9 scene gồm menu và 8 lựa chọn.
- Mở thành công 8/8 lựa chọn từ menu trên Edge qua HTTP, mỗi lượt dùng một phiên riêng. Ảnh và log nằm trong `.local/issue68/confirmed-browser-*`. Console có `WrongDocumentError` liên quan đến pointer lock khi kết thúc lượt tự động. Các lượt mở map đều hoàn tất và log không báo thiếu tài nguyên.
- Runner tích hợp trên mã cuối thoát với mã 0 và báo `All tests passed` trong `.local/issue68/tests-final.log`. `tools/ci/check_layout.py` đạt với 1.011 tham chiếu runtime.
- Trên PCK cuối, fixture bản thường đạt 42/42 hợp đồng và lối thoát, 31/31 phòng dịch vụ và vé, 32/32 hiện vật. Bản chỉnh map đạt 34/34, 31/31, 31/31 với các điều kiện riêng cho bảo vệ được bỏ qua đúng chế độ.
- Phần kiểm tra Post-B đạt 31/31, gồm khe vòm, giao cửa và va chạm. Số liệu PCK, log và ảnh gốc lưu ở `.local/issue68/`.
