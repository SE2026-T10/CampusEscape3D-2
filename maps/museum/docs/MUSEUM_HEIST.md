# Museum Heist

## Giới thiệu

- **Tên hiển thị:** Museum Heist
- **Map ID:** `museum`
- **Thể loại:** lén lút góc nhìn thứ nhất, graybox thử nghiệm
- **Ý tưởng:** xâm nhập một bảo tàng ban đêm, lấy thẻ nhân viên trong khu vực hạn chế rồi tìm tới lối thoát chính.

Museum Heist hiện dùng prop low-poly ghép từ nhiều mesh thay cho khối màu đơn: tủ kính, bust/pedestal, tranh, quầy, bench, kệ hồ sơ, bàn an ninh, tủ gỗ, cột và dây phân cách. Scene `museum_wings.tscn` mở rộng không gian thành một sảnh nối các gallery Historical/Ancient, restricted corridor/archive và security area. Cửa vào có khung đá, cánh gỗ mahogany, nẹp đồng và tay nắm; phía trên cửa là bảng chào mừng 3D bằng gỗ tối, viền đồng và chữ serif màu champagne. Player bắt đầu ở bậc ngoài cửa đóng, nhìn thẳng về cửa và bảng. Map vẫn là graybox gameplay, chưa có camera, vault, puzzle, artifact mục tiêu hay nhiều exit riêng.

Hai nhóm artwork được bố trí thành diptych tại Historical Gallery và triptych tại Ancient Gallery, với tâm khung cao 1.9 m và hướng về phía lối xem trong sảnh. Tượng Terpsichore của Canova được tái sử dụng từ ISG Museum, kèm nhãn triển lãm; tủ kính Ancient Gallery trưng bày thêm pocket watch Poly Haven. Các artwork và đồng hồ chỉ để trình bày, không thêm collider, tương tác hoặc thay đổi navmesh.

### Welcome sign

The non-colliding plaque above the exterior lintel faces the initial player spawn and displays:

`WELCOME TO THE MUSEUM MAP`

`Good luck with completing the task.`

Its title is larger than the subtitle; mahogany, bronze trim, serif lettering and a warm accent light match the entrance. The sign is part of the level scene and remains visible throughout preparation without changing StartingDoor interaction or animation.

## Cốt truyện

Người chơi xuất hiện ở bậc ngoài bảo tàng sau giờ đóng cửa, trong trạng thái chuẩn bị. Họ có thể di chuyển quanh khu vực ngoài, nhìn cửa và nhấn **E** để mở cửa vào. Sau khi cửa mở hoàn tất, mission mới bắt đầu: đi vào sảnh, tới vùng hạn chế, lấy thẻ nhân viên, tới vùng cửa thoát để kích hoạt Objective 5, rồi quay lại lối vào chính (`StartingDoor`), bước ra **phía ngoài** bảo tàng và nhấn **E** tại `StartingDoor` để thoát. Đi vào vùng thoát chỉ hoàn tất Objective 4; đứng ở trong cửa chính hoặc đứng ngoài mà không nhấn E đều không thắng. `StartingDoor` và `ExitDoor` là hai cơ chế riêng.

Map hiện không có artifact mục tiêu, vault, clue, câu đố hay nhánh nhiệm vụ bảo tàng. Các nội dung này là hướng phát triển, không phải phần chơi hiện có.

## Thiết kế bản đồ

Không gian trong nhà có footprint 60 × 44 m (X=-20..40, Z=-22..22), floor collider liên tục, perimeter collision và wall divider tạo các gallery/phòng có lối đi thông nhau. Bên ngoài cửa phía Tây, landing đá 7.2 × 18 m có collision trùng kích thước mesh; hai tường đá chạy dọc hai bên và một tường sau chặn mép ngoài. Mặt trước dẫn vào cửa vẫn mở. Tuyến nhiệm vụ và các objective IDs không đổi:

| Khu vực gameplay | Vị trí gần đúng (X, Z) | Nội dung hiện có |
|---|---:|---|
| Entrance / điểm bắt đầu | (-22, 0) ngoài tường phía Tây | Sân/bậc đá có sàn collision liền, tường biên hai bên và tường sau; bảng chào mừng 3D phía trên cửa, cửa gỗ đóng và khung cửa bảo tàng; nhấn E để bắt đầu lượt chơi |
| Lobby | (-15, 0) | Quầy lễ tân, ghế nhân viên, bench, hai chậu cây, cột và đèn |
| Exhibition Hall | (-4, 2) | Tủ kính, bệ đá có bust, tượng bust độc lập, tranh và dây phân cách |
| Historical Gallery | (5, -18.5) | Sàn/ceiling riêng, divider và exhibit; kết nối về central hall qua các opening |
| Ancient Gallery | (5, 18.5) | Sàn/ceiling riêng, bust, tủ kính, cột trang trí và exhibit |
| Restricted Corridor | (25, -10) | Lối vào có signage, objective trigger và waypoint HUD |
| Restricted Archive | (35, -10) | Kệ hồ sơ, cabinets, thẻ nhân viên và staff access door |
| Security Area | (31, 10) | Sàn/ceiling riêng, cabinet và bàn điều khiển có hai màn hình, phím/đèn báo, ghế |
| Main Exit | (-15, 11) | Trigger tiếp cận, tuần tra ExitGuard và cửa thoát chính |

Các tủ, quầy, bệ, kệ, bench, cột và chậu có collision tương ứng; tranh gắn tường không có collision, còn cả trụ lẫn dây barrier có collision để chặn đường đi. StaticBody prop dùng physics layer mặc định `1`, nằm trong `GuardVision.sight_mask = 3`, nên mesh kính vẫn chặn raycast tầm nhìn dù vật liệu nhìn xuyên được.

Navmesh được bake từ static collider sources thuộc hai nhóm `museum_navmesh_sources`: `NavigationRegion3D` (floor/perimeter) và `MuseumDecor` (props cùng child `MuseumWings` chứa divider/props mới). Bake AABB bao phủ footprint trong nhà mới và đủ cao để các divider trở thành chướng ngại, nhưng không bao gồm mặt trên tường như bề mặt có thể đi. Display-case `NavigationObstacle3D` khai báo footprint carve đủ clearance; runtime avoidance của riêng tủ bị tắt để tránh xung đột với route đã carve. `maps/museum/tools/bake_navigation.tscn` rebuilds `resources/museum_navmesh.tres` sau khi collision/layout đổi. Automated suite kiểm tra fresh bake, route connectivity giữa wings, detour quanh LobbyDisplayCase và guard movement; vẫn nên xác nhận cảm giác di chuyển/presentation bằng playtest trong Godot.

StartingDoor là cánh cửa animated có collision runtime, đặt ngoài các static navmesh source groups để cửa đóng không bị bake thành chướng ngại cố định. West wall sections/lintel vẫn là static sources và opening được đưa vào navmesh bake.

## Hiding và stealth

Museum có chín `HidingSpot` tương tác bằng E: bốn điểm đã có ở lobby/cột/tượng/kệ và năm điểm mới phía sau exhibit ở Historical Gallery, Ancient Gallery và Archive. Mỗi hiding spot đặt ở phía sau prop có collider, nên cover dựa trên LOS vật lý thay vì invisibility. Khi đứng trong tầm và nhìn spot, prompt hiển thị `[E] Hide`; thao tác đặt player vào vị trí nấp, crouch và khóa movement. Nhấn E lần hai hoặc tương tác cùng spot sẽ trả player ra vị trí thoát và khôi phục stance bình thường. Regression kiểm tra từng spot có collider cover trên đường tiếp cận.

Năm guard bật `expanded_security`: người chơi được che giấu khi vào nấp unseen/crouched và cover vật lý hoặc góc đứng của guard không còn ray-open. Guard tiếp tục patrol/investigate/chase bình thường; nếu nghi ngờ hoặc điều tra gần spot, guard có thể kiểm tra vị trí nấp. LOS vẫn quyết định phát hiện, không dùng khoảng cách riêng để vô hiệu AI.

Stealth HUD hiển thị SAFE, HIDDEN, SUSPICIOUS hoặc DETECTED; thanh detection tiếp tục dùng guard meter và màu vàng/đỏ. Objective panel dùng khung tối trong suốt, border đồng ấm và hierarchy rõ hơn.

## Mục tiêu

Map dùng chuỗi tuyến tính gồm năm mục tiêu bắt buộc. ObjectiveManager chưa khởi tạo và mission HUD ẩn trong preparation; cửa vào hoàn tất mở mới kích hoạt mục tiêu đầu tiên:

1. Vào bảo tàng.
2. Tới vùng hạn chế.
3. Lấy thẻ nhân viên.
4. Tới vùng lối ra chính (ExitTrigger, bên trong).
5. Thoát qua cửa chính (`StartingDoor`) bằng cách bước ra ngoài và nhấn E tại `StartingDoor`.

Không có mục tiêu tùy chọn. Thẻ chỉ có thể nhặt khi mục tiêu lấy thẻ đang hoạt động. `ExitTrigger` ở phía trong chỉ hoàn tất Objective 4 và không gọi thắng. `ExitDoor` trong `museum_heist.tscn` đặt `objective_id = &""` để giữ hành vi cửa khóa riêng và không hiện `[E] Escape` hay kích hoạt thắng tại khu vực Objective 4. Khi Objective 5 (`escape`) ACTIVE, `StartingDoor` chỉ hiện `[E] Escape` và cho phép hoàn tất mission / vào `WIN` khi người chơi đứng ở phía ngoài bảo tàng (`is_player_outside()`) và nhấn E qua `PlayerInteractor`; đứng bên trong hoặc trước Objective 5 sẽ không hiện prompt thoát. Wayfinding Objective 5 (`MainExitIndicator`) đọc trực tiếp global position của `StartingDoor` (`(-20, 0.225, 0)`), không dùng `ExitDoor` làm điểm đích. Cửa nhân viên từ chối người chơi chưa lấy thẻ; prompt dùng chung của cửa nêu lý do cần thẻ. Thẻ là mục tiêu/pickup trong `AccessCard`; map hiện không bật inventory cho player.

Trong lúc `reach_restricted` active, `RestrictedAreaIndicator` bên trong `ObjectiveHud` hiển thị hướng tương đối theo camera và khoảng cách tới `RestrictedArchiveWaypoint`. Widget ẩn trước objective này và sau khi vào vùng hạn chế; nó chỉ hỗ trợ wayfinding, không thay đổi objective progression.

## Bị bắt và reset mission

Nếu guard bắt người chơi, flow dùng chung chuyển sang `CAUGHT`, đóng băng player/guards và chờ reset delay hiện tại. `StealthDirector` đưa player về spawn và guard về start với patrol/detection memory đã reset. Museum cấu hình `GameFlow.caught_reset_state = PREPARATION`, nên lượt chơi không tiếp tục tại vị trí checkpoint hay giữ cửa vào mở.

Khi flow trở lại `PREPARATION`, `MissionStartController` reset attempt một cách idempotent: lưu/áp dụng lại spawn Transform ban đầu, xóa crouch/hiding và reference trong hiding spot, trả access card về pickup transform, xóa noise event, deactivate toàn bộ objective, đóng/khóa StaffDoor và khôi phục ExitDoor. StartingDoor hủy Tween còn chạy (nếu có), phục hồi local transform đóng cùng collision panel, mở lại interaction và xóa cờ mở. Mission HUD cùng stealth HUD ẩn; guards, StealthDirector và NoiseSystem không process. Player vẫn có thể đi lại bình thường trong sân ngoài cửa.

Người chơi phải nhìn cửa và nhấn E lại. Door Tween vẫn là điểm duy nhất gọi `GameFlow.start_mission()`; chỉ khi hoàn tất thì controller tạo lại objective đầu tiên, bật guards/stealth/noise và hiện HUD. `StartingDoor` chỉ kích hoạt escape victory khi Objective 5 (`escape`) đang ACTIVE và người chơi đứng ngoài cửa chính; `ExitDoor` giữ nguyên logic riêng và không bị gộp vào `StartingDoor`. Các map khác giữ caught-respawn mặc định về PLAYING. Museum hiện không đặt checkpoint trong map; reset của Museum luôn trả attempt về trạng thái đầu tiên.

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
| Connected Museum wings | Có; `MuseumWings` mở rộng interior lên 60 × 44 m, với Historical/Ancient Gallery, Restricted Corridor/Archive và Security Area; divider có collision thật và openings kiểm tra bằng navigation |
| Restricted-area wayfinding | Có; `RestrictedAreaIndicator` hiển thị mũi tên và khoảng cách chỉ khi mục tiêu `reach_restricted` active |
| Main-exit wayfinding | Có; `MainExitIndicator` hiển thị mũi tên/khoảng cách tới `StartingDoor` `(-20, 0.225, 0)` chỉ khi `escape` (Objective 5) active |
| Hiding locations | Có; chín E-key spots tổng cộng, năm spots mới có exhibit/cabinet collider làm cover |
| Thẻ nhân viên | Có; nhặt bằng E khi mục tiêu thẻ đang hoạt động, hoàn tất mục tiêu đó |
| Cửa nhân viên | Có; `AccessDoor`, cần hoàn thành mục tiêu lấy thẻ; mở bằng E |
| Cửa thoát (ExitDoor) | Có; `ExitDoor` giữ nguyên độc lập tại `(-15, 1.4, 14.5)` |
| StartingDoor | Có; khung/cánh có collision, prompt qua PlayerInteractor, Tween mở ở PREPARATION (chỉ bắt đầu mission khi Tween kết thúc), và hoàn tất escape Objective 5 khi nhấn E từ phía ngoài bảo tàng |
| Preparation | Có; GameFlow ở `PREPARATION`, cho phép player di chuyển nhưng chỉ cửa vào tương tác được; guard/Detection/objectives/mission HUD chưa hoạt động |
| Guard tuần tra, thị giác, thính giác | Dùng hệ thống dùng chung |
| Museum props | Có; các scene riêng cho tủ kính, bust, pedestal, hai tranh, quầy lễ tân, bench, planter, bàn an ninh, kệ hồ sơ, cột và barrier |
| Collision / tầm nhìn | Có collision cho vật cản chính; static body layer 1 chặn raycast guard vision, kể cả kính trong |
| Navigation and obstacle carving | Navmesh bake từ `NavigationRegion3D` và `MuseumDecor` (có child MuseumWings); bake AABB gồm divider nhưng loại mặt trên tường; display cases carve footprint có clearance; suite kiểm tra wing connectivity, detour/pathing và state navigation của guard |
| Camera an ninh | Chưa triển khai |
| Puzzle / bảng điện / mã vault | Chưa triển khai |
| Artifact, vault, clue, vật phẩm đánh lạc hướng | Chưa triển khai |
| Inventory, checkpoint trong lượt chơi | Các node dùng chung có trong project; map này chưa bật inventory và chưa đặt checkpoint |
| Escape qua service exit hoặc lối khác | Chưa triển khai |

## Tài nguyên và cấu trúc file

- `scenes/museum_heist.tscn` — scene chính; sàn/collider footprint 60 × 44 m, perimeter, player/guard/patrol, objective, HUD, props và game-flow nodes. West wall có opening thật và bậc ngoài cửa.
- `scenes/museum_wings.tscn` — room divider, gallery/archive/security flooring/ceilings/signage/lights, cabinet props, archive waypoint và năm hiding spots bổ sung.
- `scenes/props/museum_welcome_sign.tscn` — bảng chào mừng 3D không collision, đặt trên lintel phía ngoài và hướng về spawn; gồm hai dòng Label3D chính xác, plaque mahogany/bronze, chữ serif và đèn accent ấm.
- `scripts/restricted_area_indicator.gd` — map-local HUD arrow/distance widget, visible only during `reach_restricted`.
- `ExteriorLanding` và `ExteriorBoundaryLeft/Right/Rear` trong scene chính — floor mesh/collider khớp nhau và các tường đá vật lý giới hạn khu chuẩn bị; không thuộc navmesh source vì khu vực nằm ngoài navigation region.
- `scenes/starting_door.tscn`, `scripts/starting_door.gd` — door tương tác dùng `PlayerInteractor`; đóng khi load, xoay quanh bản lề và bắt đầu GameFlow sau khi mở xong.
- `scripts/mission_start_controller.gd` — bật guards, stealth/noise, objectives và HUD khi GameFlow vào PLAYING.
- `scenes/props/display_case.tscn` — đế gỗ, viền kim loại, kính có collision, cổ vật và đèn trong tủ.
- `scenes/props/statue_bust.tscn`, `art_pedestal.tscn`, `decorative_column.tscn`, `museum_wall_segment.tscn`, `museum_storage_cabinet.tscn` — bust nhiều mesh, bệ nhiều tầng, cột có chân/thân/đầu, wall divider plaster/brass và cabinet có collision.
- `scenes/props/painting.tscn`, `painting_landscape.tscn` — tranh abstract và landscape có khung, canvas và hình khối nghệ thuật.
- `scenes/props/reception_desk.tscn`, `security_station.tscn` — quầy/bàn nhiều thành phần, màn hình, chi tiết điều khiển và ghế dùng chung.
- `scenes/props/museum_bench.tscn`, `plant_pot.tscn`, `archive_shelf.tscn`, `rope_barrier.tscn` — nội thất lobby, kệ có hàng, và trụ dây phân cách.
- `resources/museum_navmesh.tres` — navmesh đã bake với bounds phù hợp khu interior mở rộng, source từ ba static collider groups; các display cases carve footprint.
- `tools/bake_navigation.tscn`, `tools/bake_navigation.gd` — tool scene/script để rebake navmesh từ project root.
- `tests/museum_heist_tests.gd` — suite map-specific được gọi bởi `tests/test_scene.gd`.
- **Model/material:** Không có model/texture art phù hợp trong Museum, shared hoặc tutorial; ghế nhân viên tái sử dụng `shared/scenes/props/chair.tscn`. Các prop khác dùng primitive mesh và material `StandardMaterial3D` riêng (gỗ, đồng, đá, kính, lá, màn hình); không thêm asset ngoài hoặc phụ thuộc asset map khác.
- `docs/MUSEUM_HEIST.md` — tài liệu trạng thái map này.
- `scripts/` — gồm `starting_door.gd` và `mission_start_controller.gd` cho preparation/start; phần gameplay còn lại dùng shared systems. `assets/` hiện chưa có asset riêng.
- `shared/` và `features/` — mã nguồn các hệ thống được scene tham chiếu; map không sao chép player hoặc guard AI.

## Tích hợp với hệ thống chung

- **Player:** instance `shared/scenes/player/player.tscn`, gồm điều khiển góc nhìn thứ nhất, di chuyển, ngồi thấp, noise, tương tác E và phản hồi người chơi. Cấu hình mặc định không bật inventory hoặc stamina.
- **Guards:** instance scene guard và dùng `Guard`, `GuardVision`, `GuardHearing`, `PatrolRoute`/`PatrolPoint` dùng chung.
- **HUD:** `StealthHud` hiển thị trạng thái lén lút; `ObjectiveHud` hiển thị năm mục tiêu và child `RestrictedAreaIndicator` chỉ đường tới archive trong bước objective tương ứng.
- **Objectives:** `ObjectiveManager` cấu hình chuỗi tuyến tính; trigger dùng `ObjectiveTrigger`, pickup dùng `AccessCard`, cửa dùng `AccessDoor` và `ExitDoor`.
- **Luồng trò chơi:** Museum cấu hình GameFlow bắt đầu ở `PREPARATION` và caught reset quay lại `PREPARATION`. StartingDoor gọi `GameFlow.start_mission()` khi animation hoàn thành; controller scene-local bật `Guards`, `StealthDirector`, `NoiseSystem`, ObjectiveManager và mission HUD. Khi bị bắt, controller reset card, doors, objectives/noise/HUD và trạng thái cửa vào. `ExitDoor` chỉ hoàn thành mission theo objective chain hiện tại.
- **Catalog/menu:** entry `museum` trong `LevelCatalog` tạo nút Museum Heist trong main menu. Restart tải lại scene Museum và menu chính dùng flow chung.

## Cách mở và chơi map

1. Chạy project bằng Godot 4.7.2.
2. Chọn **Museum Heist** tại main menu.
3. Ở bậc ngoài, nhìn cửa và nhấn **E** (hoặc dùng WASD để đứng trong tầm); đợi cửa mở xong để bắt đầu nhiệm vụ.
4. Điều khiển bằng **WASD**, nhìn bằng chuột, **Shift** chạy, **C/Ctrl** ngồi thấp, **E** tương tác và **Esc** tạm dừng/resume.
5. Đi qua lần lượt các vùng mục tiêu trên HUD, nhặt thẻ khi được yêu cầu, rồi tương tác với cửa chính.

## Kiểm thử

| Kiểm tra gần nhất | Kết quả |
|---|---|
| Import project và `tools/ci/check_scripts.gd` | Passed — Godot 4.7.2; 394 scripts |
| `python tools/ci/check_layout.py` | Passed — 1008 runtime references |
| `tools/ci/check_map_contract.gd` | Passed |
| Focused Museum, GameFlow, Objective và stealth-loop suites | Passed — 0 failures; gồm hai capture→PREPARATION→StartingDoor→PLAYING cycles, state/collision/card/access/exit/noise/HUD reset và các regression Museum hiện có |
| Full `tests/test_scene.tscn` | Passed — tất cả registered suites |
| `tools/qa_flow.gd` | Passed — 15 checks, 4 levels loaded |
| `tools/map_flow.gd` | Passed — 244 checks, 48 level loads, 3 cycles |
| Visual editor playtest | Chưa chạy |

Godot test/map-flow logs có `body->get_space() is null` từ guard navigation callback và ObjectDB/resource cleanup warnings lúc teardown; tất cả test assertions và các lệnh trên đều trả mã thành công. Visual playtest trong editor chưa chạy, nên cần xác minh presentation, interaction clearance, guard/player bị kẹt và cảm giác di chuyển trực tiếp.

## Hướng phát triển

- Mở rộng các khu hiện tại bằng vault/maintenance area, camera bảo mật, clue và puzzle có điều kiện mở cửa nhất quán.
- Tạo ít nhất hai tuyến thoát độc lập với prerequisites và tác động gameplay riêng.
- Bổ sung vật phẩm distraction, mục tiêu tùy chọn và checkpoint nếu cần.
- Thêm camera, vault, puzzle, artifact và các exit phụ mà không làm hỏng objective chain hiện tại.
- Thêm test gameplay riêng cho mục tiêu, tương tác bị khóa, guard navigation, reset và các đường thoát.
