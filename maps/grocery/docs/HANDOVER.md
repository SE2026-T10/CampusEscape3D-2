# Bàn giao: map Morning Grocery

Bản ghi lại toàn bộ công việc từ lúc bắt đầu làm map tạp hóa đến ngày 01/12/2026: mục tiêu, các quyết định, những gì đã làm và đã kiểm tra, những gì còn thiếu, và cách làm tiếp. Chỉ ghi những điều đã xác minh trong quá trình làm; điều chưa xác minh được nêu rõ.

> ## Cập nhật ngày 14/12/2026
>
> Mục 2 đã viết lại theo luật hiện tại. Các mục 3-12 là bản ghi ngày 01/12/2026. Chỗ nào khác thì theo phần này và `README.md`.
>
> - **Nhiệm vụ:** trộm **3 món** (không phải 1), đồ nằm **trong** gian hàng (không phải trên nóc kệ). Có két ở phòng quản lý, cần thẻ và mã.
> - **Cửa thoát:** cửa kho ở **x = -25** (không phải -20). Cả hai cửa là loại đi xuyên qua, không nhấn E. Cửa chính khóa sau khi vào.
> - **NPC:** **5 nhân viên, 7 khách**.
> - **Đã làm:** camera, cầu dao, kho đồ, ném đồ đánh lạc hướng, test riêng của map (`tests/grocery_tests.gd`), `README.md`, merge `main` lần đầu.
> - **Chuông két** gọi nhân viên kể cả trước khi trộm; mọi tiếng động khác lúc đó vẫn bị bỏ qua.
> - **Chưa có:** chỗ trốn (trạng thái HIDDEN không bao giờ xuất hiện).

## 1. Mục tiêu và các quyết định đã chốt

Làm một map mới: **đột nhập siêu thị buổi sáng để trộm ba món đồ**.

| Chủ đề | Quyết định |
|---|---|
| Thời gian | Buổi sáng (đổi từ ban đêm ở ý tưởng đầu). Có nắng, bầu trời, đường phố nhìn từ cửa sổ. |
| Bảo vệ | **Không có guard bảo vệ.** |
| Nhân viên | Dùng đúng AI guard dùng chung (PATROL / INVESTIGATE / CHASE). Là bên duy nhất bắt được người chơi. |
| Khách hàng | Giống guard về tuần tra và tầm nhìn, nhưng **không bao giờ đuổi hay bắt**. Chỉ làm nhân chứng. |
| Khi khách thấy kẻ trộm | Khách báo cáo, **nhân viên chuyển thẳng sang CHASE** (đã chọn phương án "đuổi thẳng", không phải "đi điều tra"). |
| Món đồ | Random mỗi lần vào map hoặc Restart (5 món, 15 vị trí). Bị bắt rồi hồi sinh thì **giữ nguyên** món và vị trí. |
| Quy mô | Siêu thị cỡ lớn kiểu Mỹ, khoảng 80 x 44 m, tường cao 6 m, có mái. |
| Tốc độ người chơi | Đi 4,2 / chạy 6,5 / cúi 2,2 m/s (mặc định chung là 3,5 / 5,5 / 1,8). **Bật stamina.** Chỉ áp dụng cho map này. |
| Nguyên tắc | **Không sửa `shared/` và `features/`** (trừ một entry catalog và một dòng test). Mọi logic riêng nằm trong `maps/grocery/`. |

## 2. Cách chơi hiện tại

1. Người chơi xuất hiện ngoài phố, đi vào bằng cửa chính. Cửa chính khóa lại sau lưng và không dùng để thoát.
2. Tờ **Shopping List** hiện ba món cần lấy. Mỗi món có viền vàng, cột sáng và dấu "!" kèm khoảng cách, nằm trong gian hàng. Lấy bằng **E**.
3. Khoảng một nửa số lượt có **két**: món thứ ba nằm trong két ở phòng quản lý.
   - Lấy **thẻ nhân viên** (dấu "!" xanh) để mở cửa phòng quản lý.
   - Đọc **tờ ghi nhớ** (dấu "!" xanh) để biết mã bốn số, rồi nhập vào két.
   - Nhập sai mã làm chuông kêu, nhân viên gần đó tới xem. Sai ba lần thì két khóa 20 giây.
4. Trước khi lấy món đầu tiên, nhân viên và camera không để ý người chơi. Sau đó khách nhìn thấy đủ ~1,5 giây (lâu hơn nếu cúi) sẽ gọi nhân viên trong bán kính 60 m.
5. Đủ ba món thì **đi xuyên qua** cửa kho (tường bắc, x = -25) hoặc cửa sau (tường đông, z = -12) để thoát. Chưa đủ thì cửa chặn lại và báo lý do.
6. Bị bắt thì về lại ngoài phố: bộ mục tiêu và vị trí giữ nguyên, đồ đã lấy trở về chỗ cũ, két khóa lại.

Chuỗi nhiệm vụ: `enter_store` → `steal_item` → `reach_exit` → `escape`.

## 3. Bố cục map

Hệ trục: x hướng đông, z hướng nam. Sàn bán hàng z từ -30 đến 14, phố z từ 14 đến 20.

- **Phía trước:** lối vào x -3..3; 4 ô cửa kính nhìn ra phố; 4 làn thu ngân (thu ngân đi lại phía sau quầy); bàn dịch vụ khách hàng; bãi xe đẩy; chồng giỏ.
- **Khu rau củ quả:** 10 bàn (x -34..-10); 4 pallet hàng theo mùa ở phía đông.
- **Lối đi:** 11 dãy kệ đôi cao 2 m dọc theo trục z, tạo 10 lối đi có biển "AISLE 1-10"; một lối ngang giữa cửa hàng (z -12..-8).
- **Quầy và tủ:** deli & bakery (tường tây); tủ sữa (sát tường kho); quầy thịt & hải sản (tường bắc); tủ đông (tường đông) và một dãy tủ đông giữa; kệ cao 2,6 m sát tường.
- **Kho (góc tây bắc):** x -40..-6, z -30..-24; 3 giá pallet, thùng hàng; cửa vào từ cửa hàng ở x -17..-13.
- **Ngoài trời (chỉ để nhìn, không va chạm):** đường, xe đỗ, cây, nhà đối diện.
- **Mái:** mái phẳng có gờ, mái hiên, biển "MORNING GROCERY", 45 tấm đèn trần phát sáng.

## 4. NPC

- **7 nhân viên** (`GroceryStaff`): 2 thu ngân, 1 nhân viên khu trước, 1 nhân viên lối ngang, 1 nhân viên rau củ, 2 nhân viên kho. Mặc áo polo trắng, tạp dề màu, bảng tên.
- **12 khách hàng** (`Shopper`): 6 người đi dọc các lối đi (1, 3, 5, 7, 9, 10), 2 ở khu rau củ, 1 ở deli, 1 ở tủ đông, 1 ở quầy thịt, 1 xếp hàng. Mỗi người một kiểu áo, quần, tóc, da, mũ, và giỏ / túi vải / balô.
- Khách tầm nhìn 12 m, góc 100 độ, đi 1,0-1,3 m/s. Khách bỏ qua tiếng động và bỏ qua người chơi khi chưa lấy đồ.

## 5. Cấu trúc file

Mọi thứ nằm trong `maps/grocery/`:

| File | Vai trò |
|---|---|
| `scenes/grocery_morning.tscn` | Scene chính. **Do tool sinh ra, đừng sửa tay.** |
| `resources/grocery_navmesh.tres` | Navmesh. Do tool sinh ra. |
| `tools/build_grocery.gd` | Nguồn sự thật của bố cục: dữ liệu kệ, quầy, tuyến NPC, vị trí món đồ. Sinh scene và bake navmesh. |
| `scripts/grocery_heist.gd` | Chọn random món và vị trí; đặt nhiệm vụ; cung cấp trạng thái HUD (`MapHudProvider`). |
| `scripts/loot.gd` | Món đồ cần trộm (kế thừa `Interactable`). Trạng thái "đã lấy" suy ra từ nhiệm vụ nên checkpoint tự khôi phục đúng. |
| `scripts/grocery_staff.gd` | Nhân viên: `Guard` cộng thêm hàm `alert(pos)` để nhận báo cáo. |
| `scripts/shopper.gd` | Khách: `Guard` nhưng không bao giờ rời PATROL, tự tính thời gian chứng kiến rồi báo cáo. Rời nhóm `guards`, vào nhóm `shoppers`. |
| `scripts/grocery_style.gd` | Đổi trang phục mô hình guard dùng chung. |
| `README.md` | **Hiện vẫn là bản copy từ template**, chưa viết nội dung. |

File chung đã sửa (chỉ thêm): `shared/scripts/game/level_catalog.gd` (một entry `GROCERY`) và `tests/map_selection_tests.gd` (một dòng `NAV_PROBE`).

## 6. Cách chạy và cách chỉnh

Godot nằm ở `D:\Godot_v4.7.2-stable_win64.exe\` (bản `_console.exe` cho dòng lệnh), version 4.7.2 đúng yêu cầu của project. Godot chưa có trong PATH.

- **Chơi thử:** mở project trong Godot, mở `maps/grocery/scenes/grocery_morning.tscn`, nhấn **F6**. Hoặc **F5** rồi chọn Morning Grocery trong menu.
- **Dựng lại sau khi sửa bố cục:**
  ```
  godot --headless --path . --script res://maps/grocery/tools/build_grocery.gd
  ```
- **Các thông số hay chỉnh:**
  - Bố cục, tuyến NPC, vị trí món đồ: các hằng số ở đầu `build_grocery.gd`.
  - Tốc độ và stamina người chơi: hàm `_add_player()` trong builder.
  - Thời gian khách phải thấy mới báo (1,5 s), thời gian chờ báo lại (8 s), bán kính báo (60 m): biến `@export` trong `shopper.gd`.
  - Độ sáng: `ambient_light_energy` trong `_add_environment()`.

## 7. Hai lỗi đã gặp và cách xử lý (cần biết nếu sửa navmesh hay tuyến NPC)

1. **NPC bị kẹt:** hai NPC đi ngược chiều trên cùng một tuyến hẹp sẽ chặn nhau. Đã tách các tuyến ra. Khi thêm NPC mới, tránh đặt hai tuyến cách nhau dưới khoảng 1,5 m trên cùng một lối.
2. **Navmesh nằm cao hơn sàn 0,5 m:** bake của Godot đặt bề mặt đi được cao hơn sàn khoảng 2 lần `cell_height`. Điểm góc đường đi nằm "ngay trên đầu" guard nên không bao giờ được coi là đã tới, khiến bộ đếm kẹt của guard báo sai. Đã sửa bằng hàm `_seat_navmesh_on_floor()` trong builder (hạ toàn bộ đỉnh xuống y = 0). **Không bỏ bước này** khi đổi cách bake.

## 8. Đã kiểm tra những gì (và chưa)

Đã chạy, đều đạt:
- `tools/ci/check_scripts.gd`: 268 script biên dịch được.
- `tools/map_flow.gd`: 148 check, 36 lần load map, 3 chu kỳ (menu → map → Restart → thoát menu, dọn node sạch) cho cả Morning Grocery.
- Kiểm thử thủ công bằng script tạm (không nằm trong repo): scene load và NPC tuần tra; mọi điểm tuần tra nằm trên navmesh; có đường đi từ lối vào tới cửa sau; 60 giây chạy không có sự kiện kẹt; kịch bản khách báo cáo thì cả 7 nhân viên chuyển sang CHASE; thông số tốc độ áp dụng cho map này và không đổi ở Tutorial.

**Chưa làm hoặc chưa xác minh:**
- Chưa chạy full `tests/test_scene.tscn` (khoảng 17 phút) và `tools/qa_flow.gd`.
- **Chưa có test riêng của map**, chưa đăng ký vào `tests/test_scene.gd`.
- **Chưa chơi thử bằng tay** và chưa nhìn hình trong editor: độ sáng, cảm giác tốc độ, độ khó của việc lấy đồ trên đỉnh kệ, cảnh phố đều chưa được người nhìn qua.
- Việc kẻ trộm có thể bị bắt (nhân viên thấy và đến gần) và chuyển cảnh thắng/thua đã chạy trong `map_flow`, nhưng chưa có test gameplay đầy đủ.

## 9. Còn thiếu so với ý định ban đầu

Người dùng đã chọn nhưng **chưa được làm**:
- Camera an ninh (có sẵn `features/security/security_camera.gd`).
- Cầu dao tắt điện, làm camera mù (có sẵn `features/puzzles/breaker_panel.gd` và `power_network.gd`).
- Bật inventory và ném đồ đánh lạc hướng (`use_inventory`, `ItemCatalog.BOTTLE`/`HARDBACK`).

Các việc khác:
- Viết `maps/grocery/README.md`; cập nhật `docs/ai/` (`MODULE_INDEX`, `FEATURE_REGISTRY`, `ARCHITECTURE`, `TESTING_GUIDE`, `CHANGELOG`) theo `AGENTS.md`.
- Test riêng cho map (random có seed, khách báo cáo, nhân viên đuổi, thoát hai cửa) rồi đăng ký vào `tests/test_scene.gd`.

## 10. Lưu ý kỹ thuật cần nhớ

- Project dùng renderer **gl_compatibility**: giới hạn khoảng 8 đèn omni trên mỗi vật thể, nên map **không có đèn omni**; cửa hàng sáng bằng ánh sáng nền bầu trời và các tấm đèn trần chỉ để trang trí. Đừng thêm nhiều đèn omni mà chưa kiểm tra.
- Kính cửa sổ có va chạm nên **chặn tầm nhìn của NPC** như tường.
- Vì khách rời nhóm `guards`, `StealthDirector` không tính khách vào trạng thái stealth (không hiện SPOTTED khi chỉ khách nhìn thấy). Khách tự reset khi level reset.
- Món đồ đặt ở đỉnh kệ (cao 2,0-2,6 m): chưa kiểm tra việc nhặt có thoải mái không.
- Chỉ riêng map này đổi tốc độ người chơi bằng ghi đè trên instance `player.tscn` trong scene.

## 11. Git và GitHub

- **Repo nhóm:** `SE2026-T10/CampusEscape3D-2`. Nhánh làm việc của map: **`feature/nvh/gro-dev`**.
- **Đã push** 8 commit map (tác giả `hoangvn013-cmd`): khung thư mục, `GroceryStyle`, `GroceryHeist`+`Loot`, `GroceryStaff`, `Shopper`, tool dựng, scene+navmesh, đăng ký catalog và test. Cộng 2 commit merge `Development`. Push lên GitHub **không ảnh hưởng `main`**; chỉ merge PR mới ảnh hưởng.
- **Hiện tại (01/12):** local và GitHub của `gro-dev` khớp nhau (`14012c1`); `main` (`6bf2d44`) và `Development` (`1223f27`) cũng đã kéo về. **Chưa có Pull Request nào** từ `gro-dev`.
- **Chưa commit:** 2 file `grocery_morning.tscn` và `grocery_navmesh.tres` chỉ khác do Godot tự thêm dòng `uid=` khi mở editor, không có thay đổi nội dung.
- **Việc merge cần cẩn thận:** `main` đã đi xa hơn `Development` nhiều (Museum mới `isg_museum`/`museum`, thay đổi K17, dọn thư mục gốc, âm thanh chuyển vào `shared`). `level_catalog.gd` ở `main` đã đổi nên **rất có thể conflict** với entry `GROCERY`. Nhánh `gro-dev` hiện chưa có Museum vì 4 commit revert đã được kéo về từ `Development`.
- **Tài khoản:** máy dùng `gh` với 3 tài khoản (`giakhanh-hub`, `hoangvn013-cmd`, `giakhanhcb05-cpu`). Tài khoản có quyền ghi là `hoangvn013-cmd`. Cấu hình git **của riêng repo này** đã đặt `hoangvn013-cmd`; cấu hình toàn máy vẫn là `Khanh Nong` (của người khác, giữ nguyên). Muốn push dùng tài khoản đúng:
  ```
  gh auth switch            # chọn hoangvn013-cmd
  git -c credential.helper= -c credential.helper='!gh auth git-credential' push origin feature/nvh/gro-dev
  ```
  (`gh auth setup-git` chưa được chạy vì nó đổi cấu hình git toàn máy.)
- **Nhánh local thừa:** `temp-grocery` (nhánh tạm) và `backup/gro-dev-old-author` (bản cũ trước khi đổi tác giả). Có thể xóa bằng `git branch -D`. Không được push.

## 12. Việc nên làm tiếp (theo thứ tự)

1. Chơi thử map bằng tay và ghi lại chỗ cần chỉnh (độ sáng, kích thước, độ khó).
2. Merge `origin/main` vào `gro-dev`, xử lý conflict `level_catalog.gd`.
3. Làm camera an ninh, cầu dao, inventory và ném đồ (mỗi thứ một commit).
4. Viết test riêng và đăng ký vào `tests/test_scene.gd`.
5. Viết `README.md` của map và cập nhật `docs/ai/`.
6. Chạy full `test_scene.tscn`, `qa_flow.gd`, `map_flow.gd`.
7. Mở Pull Request vào `Development` (hoặc `main`, theo thống nhất của nhóm), để dạng Draft nếu muốn nhóm xem trước.
