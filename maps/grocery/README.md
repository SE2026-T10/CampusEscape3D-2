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

Cầu dao cạnh phòng quản lý tắt toàn bộ camera. Chai và sách nhặt được có thể ném (F) để đánh lạc hướng.

## Sửa map

`tools/build_grocery.gd` là nguồn của scene và navmesh. **Đừng sửa tay file `.tscn`**, hãy sửa dữ liệu trong tool rồi dựng lại:

```
godot --headless --path . --script res://maps/grocery/tools/build_grocery.gd
```

| File trong `scripts/` | Vai trò |
|---|---|
| `grocery_heist.gd` | Chọn món, vị trí, két; nhiệm vụ; model các món cần lấy |
| `loot.gd`, `grocery_marker.gd` | Món cần lấy và dấu "!" chỉ đường |
| `grocery_item_pickup.gd` | Thẻ, chai, sách nhặt được |
| `grocery_staff.gd`, `shopper.gd`, `grocery_camera.gd` | Nhân viên, khách, camera |
| `grocery_front_door.gd`, `grocery_exit_door.gd` | Cửa chính và hai cửa thoát |
| `grocery_list_panel.gd`, `grocery_objective_hud.gd`, `grocery_stealth_hud.gd` | Giao diện |
| `grocery_fixture.gd`, `grocery_meshes.gd`, `grocery_products.gd`, `grocery_style.gd` | Hình gian hàng, hàng hóa, trang phục |

## Kiểm thử

`tests/grocery_tests.gd` được gọi từ `tests/test_scene.gd`. Lịch sử quyết định: `docs/HANDOVER.md`.
