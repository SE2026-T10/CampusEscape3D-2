# Morning Grocery

Đột nhập một siêu thị lớn vào buổi sáng, trộm 3 món đồ rồi thoát ra mà không bị nhân viên bắt.

- **Phụ trách:** `hoangvn013-cmd`, nhánh `feature/nvh/gro-dev`.
- **Chạy thử:** mở `scenes/grocery_morning.tscn` rồi nhấn F6, hoặc chọn *Morning Grocery* trong menu.

## Luật chơi

1. Đi vào bằng cửa chính. Cửa khóa lại sau lưng người chơi.
2. Lấy đủ 3 món trong danh sách. Món và vị trí được chọn ngẫu nhiên mỗi lần vào map: 5 loại món, 15 vị trí trong gian hàng.
   - Món cần lấy có viền vàng, cột sáng, dấu "!" vàng kèm tên và khoảng cách, nhìn được xuyên kệ.
   - Ở khoảng một nửa số lượt, món cuối nằm trong két phòng quản lý. Cần thẻ nhân viên và mã két (dấu "!" xanh).
3. Từ lúc lấy món đầu tiên, nhân viên và camera mới để ý. Khách nhìn thấy đủ lâu sẽ gọi nhân viên tới.
4. Nhập sai mã két làm chuông kêu. Nhân viên gần đó tới xem, kể cả khi chưa trộm gì.
5. Thoát bằng cửa sau (tường đông) hoặc cửa nhà kho (tường bắc) khi đã đủ 3 món. Bị bắt thì làm lại từ đầu với cùng món và vị trí.

Cầu dao cạnh phòng quản lý tắt toàn bộ camera. Nhấn **1–3** để chọn ô đồ rồi nhấn **F** để ném chai hoặc sách. Nếu không thể ném, món đồ vẫn nằm trong túi. Khi chọn thẻ nhân viên, **F** nhắc cách mở cửa phòng quản lý. Đến cửa rồi nhấn **E** để mở. Nhấn **J** để xem lại mã két đã đọc.

Sau khi thoát, chọn **Xem chi tiết** để xem từng món đã lấy trên một dòng. Bản phát triển ẩn các hình hỗ trợ gỡ lỗi khi bắt đầu. Nhấn **F3** để bật hoặc tắt chúng.

## Sửa map

`tools/build_grocery.gd` là nguồn của scene và navmesh. **Đừng sửa tay file `.tscn`**, hãy sửa dữ liệu trong tool rồi dựng lại:

```
godot --headless --path . --script res://maps/grocery/tools/build_grocery.gd
```

### Đồ vật trong `assets/`

| Thư mục | Nội dung |
|---|---|
| `items/` | 5 món cần lấy: saffron, whisky, xì gà, sữa, caviar |
| `fixtures/` | 14 loại gian hàng: kệ, tủ lạnh, quầy thịt, bàn rau, giá kho... |
| `props/` | Xe, xe tải, cây, thùng rác ngoài trời |
| `meshes/` | Hình khối hàng hóa trên kệ: hộp, chai, lon, túi, cá... |
| `materials/`, `shaders/` | Vật liệu và shader |

- **Đổi hình một món:** mở file của nó trong Godot và sửa, hoặc thay bằng model khác với cùng tên file. Món trong `items/` cần đứng trên y = 0, rộng tối đa 0,3 m và cao tối đa 0,4 m để vừa kệ.
- `tools/build_assets.gd` chỉ tạo lại file **còn thiếu**, không ghi đè file đã sửa.
- Danh mục hàng hóa và màu nhãn nằm ở `scripts/grocery_products.gd`. Chai, sách và thẻ nhân viên là đồ dùng chung của dự án (`features/inventory`).

### Script

| File trong `scripts/` | Vai trò |
|---|---|
| `grocery_heist.gd` | Chọn món, vị trí, két; nhiệm vụ; danh sách các món cần lấy |
| `loot.gd`, `grocery_marker.gd` | Món cần lấy và dấu "!" chỉ đường |
| `grocery_item_pickup.gd` | Thẻ, chai, sách nhặt được |
| `grocery_staff.gd`, `shopper.gd`, `grocery_camera.gd` | Nhân viên, khách, camera |
| `grocery_front_door.gd`, `grocery_exit_door.gd` | Cửa chính và hai cửa thoát |
| `grocery_list_panel.gd`, `grocery_objective_hud.gd` | Danh sách hàng và hướng dẫn dùng đồ. Cảnh báo và thể lực dùng HUD chung. |
| `grocery_fixture.gd`, `grocery_meshes.gd`, `grocery_products.gd` | Xếp hàng hóa lên gian hàng từ `assets/` |
| `grocery_ceiling_lights.gd` | Vẽ 45 đèn trần bằng 9 dãy MultiMesh, mỗi dãy 5 đèn |
| `grocery_style.gd`, `grocery_car.gd` | Trang phục NPC, màu xe |

## Kiểm thử

`tests/grocery_tests.gd` được gọi từ `tests/test_scene.gd`. Bộ kiểm thử bao gồm cả hai cửa thoát, có và không có két, thông báo phím F, kết quả từng món và trạng thái gỡ lỗi ban đầu.

### Chi phí vẽ cửa hàng

65 gian hàng đã gom 48.989 chi tiết thành 294 MultiMesh theo cặp hình học và vật liệu. Đèn trần dùng chung một MultiMesh cho mỗi dãy để bộ kết xuất có thể bỏ qua riêng từng dãy ngoài tầm nhìn. Các thay đổi này giữ nguyên va chạm, vật phẩm tương tác và lưới điều hướng.

Đo trên Godot 4.7.2, GL Compatibility, RTX 3050 Laptop, 1280 × 720. Dùng `seed_value = 5`, có két, tắt HUD và cố định cảnh. Mỗi góc chờ 10 khung hình rồi lấy `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`. Cả năm ảnh trước và sau khi gom đèn đều khớp từng điểm ảnh.

| Góc nhìn | Trước | Sau |
|---|---:|---:|
| Cửa chính nhìn vào | 1.332 | 1.306 |
| Ngang lối đi | 1.325 | 1.309 |
| Từ khu trước nhìn về cuối cửa hàng | 920 | 902 |
| Nhìn lên trần | 85 | 77 |
| Phòng quản lý | 666 | 666 |

Vì cả dãy đèn có thể được vẽ khi chỉ một phần lọt vào tầm nhìn, số tam giác gửi tới GPU tăng 48–336 tùy góc. Các số đo trên chỉ phản ánh số lệnh vẽ, chưa đo tốc độ khung hình.
