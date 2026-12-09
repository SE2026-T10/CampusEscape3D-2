# Museum Heist

## Giới thiệu

- **Tên hiển thị:** Museum Heist
- **Map ID:** `museum`
- **Thể loại:** lén lút góc nhìn thứ nhất, graybox thử nghiệm
- **Ý tưởng:** xâm nhập một bảo tàng ban đêm, lấy thẻ nhân viên trong khu vực hạn chế rồi tìm tới lối thoát chính.

Bản Museum Heist hiện dùng các prop low-poly ghép từ nhiều mesh thay cho các khối màu đơn: tủ trưng bày có đế gỗ, khung đồng, kính và cổ vật; bệ đá có bust; tranh có khung và hình abstract/landscape; quầy lễ tân, ghế, kệ hồ sơ, bàn an ninh, chậu cây, cột và dây phân cách. Cửa vào có khung đá sáng, cánh gỗ mahogany, nẹp đồng và tay nắm; player bắt đầu ở bậc ngoài cửa đóng. Map vẫn là graybox gameplay, chưa có camera, vault, puzzle, artifact hay nhiều exit riêng.

## Cốt truyện

Người chơi xuất hiện ở bậc ngoài bảo tàng sau giờ đóng cửa, trong trạng thái chuẩn bị. Họ có thể di chuyển quanh khu vực ngoài, nhìn cửa và nhấn **E** để mở cửa vào. Sau khi cửa mở hoàn tất, mission mới bắt đầu: đi vào sảnh, tới vùng hạn chế, lấy thẻ nhân viên, tới khu vực cửa ra rồi dùng phím **E** để thoát. Thắng chỉ khi hoàn thành chuỗi nhiệm vụ và tương tác với cửa thoát; cửa vào và `ExitDoor` có trách nhiệm tách biệt.

Map hiện không có artifact mục tiêu, vault, clue, câu đố hay nhánh nhiệm vụ bảo tàng. Các nội dung này là hướng phát triển, không phải phần chơi hiện có.

## Thiết kế bản đồ

Scene có sàn chính khoảng 40 × 30 m, bốn tường biên và các cụm prop theo từng khu vực. Bên ngoài cửa phía Tây, landing đá 7.2 × 18 m có collision trùng kích thước mesh; hai tường đá chạy dọc hai bên và một tường sau chặn mép ngoài. Mặt trước dẫn vào cửa vẫn mở. Các khu vực bên trong tạo tuyến vòng quanh vật trưng bày và điểm che khuất, nhưng không đóng kín thành các phòng riêng:

| Khu vực gameplay | Vị trí gần đúng (X, Z) | Nội dung hiện có |
|---|---:|---|
| Entrance / điểm bắt đầu | (-22, 0) ngoài tường phía Tây | Sân/bậc đá có sàn collision liền, tường biên hai bên và tường sau; cửa gỗ đóng và khung cửa bảo tàng; nhấn E để bắt đầu lượt chơi |
| Lobby | (-15, 0) | Quầy lễ tân, ghế nhân viên, bench, hai chậu cây, cột và đèn |
| Exhibition Hall | (-4, 2) | Ba tủ kính, bệ đá có bust, tượng bust độc lập, hai tranh khác nhau và dây phân cách |
| Restricted Archive | (12, -8) | Hai kệ hồ sơ có thùng/hồ sơ, dây phân cách, trigger thẻ, thẻ và cửa nhân viên |
| Security Area | (13, 13) | Bàn điều khiển có hai màn hình, phím/đèn báo và ghế bảo vệ |
| Main Exit | (-15, 11) | Trigger tiếp cận, tuần tra ExitGuard và cửa thoát chính |

Các tủ, quầy, bệ, kệ, bench, cột và chậu có collision tương ứng; tranh gắn tường không có collision, còn cả trụ lẫn dây barrier có collision để chặn đường đi. StaticBody prop dùng physics layer mặc định `1`, nằm trong `GuardVision.sight_mask = 3`, nên mesh kính vẫn chặn raycast tầm nhìn dù vật liệu nhìn xuyên được.

Navmesh được bake từ static collider sources thuộc hai nhóm `museum_navmesh_sources`: `NavigationRegion3D` (sàn/tường) và `MuseumDecor` (props nằm ngoài region). Display-case `NavigationObstacle3D` khai báo footprint carve đủ clearance; runtime avoidance của riêng tủ bị tắt để tránh xung đột với route đã carve. `maps/museum/tools/bake_navigation.tscn` rebuilds `resources/museum_navmesh.tres` sau khi collision/layout đổi. Automated suite kiểm tra navmesh fresh bake, detour quanh LobbyDisplayCase và guard movement; vẫn nên xác nhận cảm giác di chuyển/presentation bằng playtest trong Godot.

StartingDoor là cánh cửa animated có collision runtime, đặt ngoài các static navmesh source groups để cửa đóng không bị bake thành chướng ngại cố định. West wall sections/lintel vẫn là static sources và opening được đưa vào navmesh bake.

## Hiding và stealth

Museum có bốn `HidingSpot` tương tác bằng E: sau tủ lobby, sau cột, sau tượng và sau kệ hồ sơ. Khi đứng trong tầm và nhìn spot, prompt hiển thị `[E] Hide`; thao tác đặt player vào vị trí nấp, crouch và khóa movement. Nhấn E lần hai hoặc tương tác cùng spot sẽ trả player ra vị trí thoát và khôi phục stance bình thường.

Năm guard bật `expanded_security`: người chơi được che giấu khi vào nấp unseen/crouched và cover vật lý hoặc góc đứng của guard không còn ray-open. Guard tiếp tục patrol/investigate/chase bình thường; nếu nghi ngờ hoặc điều tra gần spot, guard có thể kiểm tra vị trí nấp. LOS vẫn quyết định phát hiện, không dùng khoảng cách riêng để vô hiệu AI.

Stealth HUD hiển thị SAFE, HIDDEN, SUSPICIOUS hoặc DETECTED; thanh detection tiếp tục dùng guard meter và màu vàng/đỏ. Objective panel dùng khung tối trong suốt, border đồng ấm và hierarchy rõ hơn.

## Mục tiêu

Map dùng chuỗi tuyến tính gồm năm mục tiêu bắt buộc. ObjectiveManager chưa khởi tạo và mission HUD ẩn trong preparation; cửa vào hoàn tất mở mới kích hoạt mục tiêu đầu tiên:

1. Vào bảo tàng.
2. Tới vùng hạn chế.
3. Lấy thẻ nhân viên.
4. Tới lối ra chính.
5. Thoát qua cửa chính.

Không có mục tiêu tùy chọn. Thẻ chỉ có thể nhặt khi mục tiêu lấy thẻ đang hoạt động. Cửa thoát chỉ thắng khi mục tiêu thoát đã hoạt động và mục tiêu thẻ đã hoàn thành. Cửa nhân viên từ chối người chơi chưa lấy thẻ; prompt dùng chung của cửa nêu lý do cần thẻ. Thẻ là mục tiêu/pickup trong `AccessCard`; map hiện không bật inventory cho player.

## NPC và AI

Có **năm guard**, tất cả là instance của `shared/scenes/npc/guard.tscn`:

| Guard | Vị trí xuất phát | Hai điểm tuần tra (X, Z) |
|---|---:|---|
| LobbyGuard | (-12, 8) | (-12, 8) → (8, 8) |
| ArchiveGuard | (10, -4) | (10, -4) → (14, -10) |
| ControlGuard | (8, 10) | (8, 10) → (14, 10) |
| VaultGuard | (-8, -10) | (-8, -10) → (-3, -11) |
| ExitGuard | (-14, 11) | (-14, 11) → (-6, 12) |

Các tuyến lặp qua hai marker của từng guard. Chúng hiện là tuyến đặt trong không gian mở, không đại diện cho phòng archive/control/vault thực tế.

Trong preparation, `Guards` và `StealthDirector` bị vô hiệu hóa nên guard không patrol, nghe hoặc phát hiện player. Khi StartingDoor mở xong, controller bật lại nhóm. Sau đó guard dùng AI chung với các trạng thái **PATROL**, **INVESTIGATE** và **CHASE**. Vision kiểm tra tầm nhìn, góc nhìn và vật cản; hearing nhận noise event như bước chân. Guard có thể điều tra vị trí tiếng động ước lượng và truy đuổi khi phát hiện người chơi. Bản Museum không có AI riêng.

## Cơ chế gameplay

| Cơ chế | Trạng thái triển khai |
|---|---|
| Thẻ nhân viên | Có; nhặt bằng E khi mục tiêu thẻ đang hoạt động, hoàn tất mục tiêu đó |
| Cửa nhân viên | Có; `AccessDoor`, cần hoàn thành mục tiêu lấy thẻ; mở bằng E |
| Cửa thoát chính | Có; `ExitDoor`, cần tới đúng bước cuối của chuỗi mục tiêu và dùng E |
| StartingDoor | Có; khung/cánh có collision, prompt qua PlayerInteractor, Tween mở; chỉ bắt đầu mission khi Tween kết thúc |
| Preparation | Có; GameFlow ở `PREPARATION`, cho phép player di chuyển nhưng chỉ cửa vào tương tác được; guard/Detection/objectives/mission HUD chưa hoạt động |
| Guard tuần tra, thị giác, thính giác | Dùng hệ thống dùng chung |
| Museum props | Có; các scene riêng cho tủ kính, bust, pedestal, hai tranh, quầy lễ tân, bench, planter, bàn an ninh, kệ hồ sơ, cột và barrier |
| Collision / tầm nhìn | Có collision cho vật cản chính; static body layer 1 chặn raycast guard vision, kể cả kính trong |
| Navigation and obstacle carving | Navmesh bake từ static colliders; display cases carve footprint có clearance; suite kiểm tra detour/pathing và state navigation của guard |
| Camera an ninh | Chưa triển khai |
| Puzzle / bảng điện / mã vault | Chưa triển khai |
| Artifact, vault, clue, vật phẩm đánh lạc hướng | Chưa triển khai |
| Inventory, checkpoint trong lượt chơi | Các node dùng chung có trong project; map này chưa bật inventory và chưa đặt checkpoint |
| Escape qua service exit hoặc lối khác | Chưa triển khai |

## Tài nguyên và cấu trúc file

- `scenes/museum_heist.tscn` — scene chính; đặt prop, lighting, player/guard/patrol, objective và game-flow nodes. West wall có opening thật và bậc ngoài cửa.
- `ExteriorLanding` và `ExteriorBoundaryLeft/Right/Rear` trong scene chính — floor mesh/collider khớp nhau và các tường đá vật lý giới hạn khu chuẩn bị; không thuộc navmesh source vì khu vực nằm ngoài navigation region.
- `scenes/starting_door.tscn`, `scripts/starting_door.gd` — door tương tác dùng `PlayerInteractor`; đóng khi load, xoay quanh bản lề và bắt đầu GameFlow sau khi mở xong.
- `scripts/mission_start_controller.gd` — bật guards, stealth/noise, objectives và HUD khi GameFlow vào PLAYING.
- `scenes/props/display_case.tscn` — đế gỗ, viền kim loại, kính có collision, cổ vật và đèn trong tủ.
- `scenes/props/statue_bust.tscn`, `art_pedestal.tscn`, `decorative_column.tscn` — bust nhiều mesh, bệ nhiều tầng và cột có chân/thân/đầu cột.
- `scenes/props/painting.tscn`, `painting_landscape.tscn` — tranh abstract và landscape có khung, canvas và hình khối nghệ thuật.
- `scenes/props/reception_desk.tscn`, `security_station.tscn` — quầy/bàn nhiều thành phần, màn hình, chi tiết điều khiển và ghế dùng chung.
- `scenes/props/museum_bench.tscn`, `plant_pot.tscn`, `archive_shelf.tscn`, `rope_barrier.tscn` — nội thất lobby, kệ có hàng, và trụ dây phân cách.
- `resources/museum_navmesh.tres` — navmesh đã bake, source từ static collider groups; các display cases carve footprint.
- `tools/bake_navigation.tscn`, `tools/bake_navigation.gd` — tool scene/script để rebake navmesh từ project root.
- `tests/museum_heist_tests.gd` — suite map-specific được gọi bởi `tests/test_scene.gd`.
- **Model/material:** Không có model/texture art phù hợp trong Museum, shared hoặc tutorial; ghế nhân viên tái sử dụng `shared/scenes/props/chair.tscn`. Các prop khác dùng primitive mesh và material `StandardMaterial3D` riêng (gỗ, đồng, đá, kính, lá, màn hình); không thêm asset ngoài hoặc phụ thuộc asset map khác.
- `docs/MUSEUM_HEIST.md` — tài liệu trạng thái map này.
- `scripts/` — gồm `starting_door.gd` và `mission_start_controller.gd` cho preparation/start; phần gameplay còn lại dùng shared systems. `assets/` hiện chưa có asset riêng.
- `shared/` và `features/` — mã nguồn các hệ thống được scene tham chiếu; map không sao chép player hoặc guard AI.

## Tích hợp với hệ thống chung

- **Player:** instance `shared/scenes/player/player.tscn`, gồm điều khiển góc nhìn thứ nhất, di chuyển, ngồi thấp, noise, tương tác E và phản hồi người chơi. Cấu hình mặc định không bật inventory hoặc stamina.
- **Guards:** instance scene guard và dùng `Guard`, `GuardVision`, `GuardHearing`, `PatrolRoute`/`PatrolPoint` dùng chung.
- **HUD:** `StealthHud` hiển thị trạng thái lén lút; `ObjectiveHud` hiển thị năm mục tiêu được cấu hình riêng cho Museum.
- **Objectives:** `ObjectiveManager` cấu hình chuỗi tuyến tính; trigger dùng `ObjectiveTrigger`, pickup dùng `AccessCard`, cửa dùng `AccessDoor` và `ExitDoor`.
- **Luồng trò chơi:** Museum cấu hình GameFlow bắt đầu ở `PREPARATION`. StartingDoor gọi `GameFlow.start_mission()` khi animation hoàn thành; controller scene-local bật `Guards`, `StealthDirector`, `NoiseSystem`, ObjectiveManager và mission HUD. `ExitDoor` chỉ hoàn thành mission theo objective chain hiện tại.
- **Catalog/menu:** entry `museum` trong `LevelCatalog` tạo nút Museum Heist trong main menu. Restart tải lại scene Museum và menu chính dùng flow chung.

## Cách mở và chơi map

1. Chạy project bằng Godot 4.7.2.
2. Chọn **Museum Heist** tại main menu.
3. Ở bậc ngoài, nhìn cửa và nhấn **E** (hoặc dùng WASD để đứng trong tầm); đợi cửa mở xong để bắt đầu nhiệm vụ.
4. Điều khiển bằng **WASD**, nhìn bằng chuột, **Shift** chạy, **C/Ctrl** ngồi thấp, **E** tương tác và **Esc** tạm dừng/resume.
5. Đi qua lần lượt các vùng mục tiêu trên HUD, nhặt thẻ khi được yêu cầu, rồi tương tác với cửa chính.

## Kiểm thử

| Kiểm tra trong phiên thay props | Kết quả |
|---|---|
| `python tools/ci/check_layout.py` | Passed — 998 runtime references |
| `tools/ci/check_scripts.gd` | Passed — 393 scripts |
| Focused `MuseumHeistTests` | Passed — 0 failures, bao gồm spawn grounding, di chuyển ngang chạm cả hai tường biên, tường sau và passage qua cửa mở |
| `tools/map_flow.gd` | Passed — 244 checks, 48 level loads, 3 cycles; bao gồm pause/resume, Restart và return-to-menu |
| Full `tests/test_scene.tscn` | Chưa hoàn tất; đã dừng sau hơn 6 phút, không có kết quả tổng thể |

Visual playtest trong editor chưa chạy. Bố cục/hình ảnh ngoài cửa, collision từ góc nhìn thứ nhất, guard/player bị kẹt và cảm giác di chuyển vẫn cần xác minh trực tiếp trong editor. Godot 4.7.2 validation executable có sẵn ngoài `PATH`; các kết quả trên chạy bằng executable đó.

## Hướng phát triển

- Thay không gian mở bằng lobby, exhibition hall, restricted archive, security control room, vault và maintenance area có kết nối, vật cản và collision rõ ràng.
- Thêm artifact/vault, clue, puzzle bảo mật, camera có thể vô hiệu hóa và điều kiện mở cửa nhất quán.
- Tạo ít nhất hai tuyến thoát độc lập với prerequisites và tác động gameplay riêng.
- Bổ sung vật phẩm distraction, các mục tiêu tùy chọn, checkpoint/hiding spots nếu cần.
- Thêm camera, vault, puzzle, artifact và các exit phụ mà không làm hỏng objective chain hiện tại.
- Thêm test gameplay riêng cho mục tiêu, tương tác bị khóa, guard navigation, reset và các đường thoát.
