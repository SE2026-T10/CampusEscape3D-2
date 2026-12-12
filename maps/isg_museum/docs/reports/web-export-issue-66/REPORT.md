# Issue #66 — Tách tài nguyên dựng ISG Museum khỏi bản Web

Đối chứng trên `d49ecab` bằng Godot 4.7.2 stable, `--export-pack Web`. Trước và sau dùng cùng mã nguồn, chỉ thay bộ lọc của preset Web. Bản Web đầy đủ sau sửa tạo `index.pck` có cùng SHA-256 với gói đối chứng sau sửa.

| Phạm vi | Trước | Sau | Giảm |
|---|---:|---:|---:|
| PCK (byte) | 651.927.280 | 582.772.584 | 69.154.696 |
| PCK (MiB) | 621,73 | 555,78 | 65,95 (10,61%) |
| Payload quy về ISG (MiB) | 558,70 | 492,75 | 65,95 |

Đo trước nén HTTP. Phần ISG gồm payload đường dẫn gốc và các mục Godot sinh được ánh xạ qua tệp `.import` hoặc `.remap`. Mốc 173,0 MiB trong issue là dung lượng ứng viên, không phải số đo giảm.

| Tài nguyên dưới `maps/isg_museum/assets/models/` | Payload import trước | Sử dụng và quyết định |
|---|---:|---|
| `vegetation/tree_small_02/tree_small_02_2k.gltf` | 58.966.251 B | Nguồn dựng ba LOD cây và atlas lá. Loại model khỏi Web. |
| `vegetation/potted_plant_01/potted_plant_01_2k.gltf` | 5.555.767 B | Nguồn dựng chậu dẫn xuất. Loại model khỏi Web. |
| `exhibits/terpsichore_lyran/terpsichore_lyran_by_canova.glb` | 4.631.029 B | Nguồn dựng tượng dẫn xuất. Loại model khỏi Web. |
| Texture cây và chậu | Theo từng tệp trong bảng kê | Scene môi trường tham chiếu trực tiếp nhiều texture. Giữ. |
| `exhibits/terpsichore_lyran/terpsichore_lyran_by_canova_0.jpg` | Theo bảng kê | Texture đóng gói riêng, giữ đến khi xác minh riêng. |
| Scene `maps/isg_museum/scenes/museum_geometry.tscn` | 30.986.637 B | Hình học và vật liệu đang chơi. Giữ. |
| Các normal map 2K của vật liệu và props | Tối đa khoảng 5.592.484 B mỗi mục | Ứng viên tối ưu riêng nếu cần giảm tiếp. Giữ trong đợt này. |
| `vegetation/tree_small_02/textures/tree_small_02_leaves_nor_gl_2k.jpg` | 5.592.484 B | Ứng viên rà thêm. Cần đối chiếu với quy trình bake atlas và cùng nhóm texture lá trước khi loại. |
| `architecture/italian_fountain/fountain_2.png` | 5.592.484 B | Ứng viên rà thêm. Giữ cho đến khi xác minh riêng vật liệu đài phun. |
| `derived/tree_small_02_near.scn` | 3.294.514 B | Scene dẫn xuất dùng khi dựng môi trường. Có mesh nhúng trong scene phát hành. Kiểm tra riêng mọi đường dẫn tải trước khi loại. |

Đã duyệt đệ quy phụ thuộc từ menu và catalog bằng `ResourceLoader.get_dependencies()`, gồm scene nhị phân và UID. Đối chiếu mã tải lúc chơi và manifest. Ba model gốc không nằm trong đồ thị runtime. Chênh lệch danh sách mục PCK gồm đúng ba scene import và ba tệp `.import` tương ứng. Trong các mục còn lại, chỉ bộ nhớ đệm UID thay đổi. Các tệp `.bin` nguồn không bị loại riêng. Tài nguyên nguồn, ghi công, tool và preset Windows được giữ.

### Xác minh

- `tools/ci/export_web.sh` thành công với template chính thức. Bộ kiểm tra mở được 9 scene từ PCK trong thư mục trống, gồm menu, 6 map và 2 biến thể.
- Trên gói phát hành, fixture hợp đồng đạt 42/42, hiện vật đạt 32/32. Fixture phòng dịch vụ đạt 31/31 assertion. Cảnh báo giải phóng 37 ObjectDB instance và 22 resource khi thoát fixture xuất hiện giống nhau trên gói đối chứng và gói đã giảm.
- Cả hai scene ISG trong PCK có mesh và vật liệu cây/tượng, nhận được hợp đồng và vé. Số bảo vệ đúng như thiết kế, 9 ở bản chơi và 0 ở bản chỉnh map.
- **Web qua HTTP localhost trên Edge: 8/8 lựa chọn mở đúng từ menu.** Đã kiểm tra ảnh sau khi chọn, đối chiếu giao diện, vị trí xuất phát và nhãn của từng biến thể. Các lượt từng bị timeout khi tải lại trang đã được kiểm tra trong phiên Edge riêng. Edge headless có báo pointer lock lúc chuyển/đóng trang. Kiểm thử này xác nhận mở map và hiển thị, còn các kiểm tra gameplay nêu trên chạy trực tiếp trên PCK.
- Bản sao kiểm thử chạy được `prepare_tree_lod`, `prepare_art_assets`, `apply_materials` và `apply_environment_art`. Nguồn và các scene dẫn xuất được kiểm tra độc lập với bản xuất.
- `tools/ci/check_layout.py` qua 1.008 tham chiếu runtime.
- **Runner tích hợp đạt** khi chạy `godot --headless --fixed-fps 60 --path . res://tests/test_scene.tscn`. Godot in `All tests passed` và trả mã thoát 0. Log đầy đủ: `.local/issue66/tests-fixed.log`.
- PCK, bảng kê từng mục, đồ thị phụ thuộc và log thô ở `.local/issue66/`. Bản Web ở `build/web/`.

| Lựa chọn Web | Ảnh kiểm tra trong `.local/issue66/` |
|---|---|
| Library Tutorial | `browser-map-0.png` |
| Expanded Library | `verified-browser-map-1.png` |
| K17 — 120 giây cuối | `verified-browser-map-2.png` |
| K17 — Test map không lính gác | `final-browser-map-3.png` |
| ISG Museum — Phi vụ bảo tàng | `isg-browser-map-4.png` |
| ISG Museum — Chỉnh map không bảo vệ | `isg-browser-map-5.png` |
| Museum Heist | `final-browser-map-6.png` |
| Morning Grocery | `final-browser-map-7.png` |
