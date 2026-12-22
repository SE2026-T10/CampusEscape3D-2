# Luồng dữ liệu và gameplay

Các luồng này dựa trên script dùng chung, catalog và scene hiện tại. Từng map có thể không dùng mọi feature hoặc dùng trigger/objective khác nhau.

## Khởi động → menu → map

1. `project.godot` khởi chạy `shared/scenes/ui/main_menu.tscn`.
2. `MainMenu` duyệt `LevelCatalog.LEVELS` và dựng nút cho mỗi scene; entry có `test_scene` được dựng thêm nút test.
3. Chọn nút gọi `start_level()` hoặc `start_test_level()` → scene đổi theo đường dẫn trong catalog.
4. Map scene tạo systems scene-local; các node thêm vào group như `player`, `guards`, `game_flow`, `objective_manager`, `checkpoint_manager` và `noise_system`.
5. `GameFlow._ready()` bỏ pause cũ, áp dụng settings, giữ mouse và kết nối `StealthDirector`/`ObjectiveManager` sau khi scene sẵn sàng.

## Museum Heist: preparation → starting door → mission

1. `GameFlow` bắt đầu ở `PREPARATION`; thời gian mission chưa chạy. Player được đặt ở bậc ngoài cửa đóng và vẫn có thể di chuyển.
2. Museum mission controller giữ `Guards`, `StealthDirector` và `NoiseSystem` không xử lý; `ObjectiveManager` chưa khởi tạo objective. HUD mục tiêu/stealth ẩn, nhưng HUD tương tác vẫn hoạt động.
3. `PlayerInteractor` tiếp tục raycast trong preparation nhưng chỉ nhận `Interactable` có `available_during_preparation`. `StartingDoor` là object duy nhất được opt-in; ngoài tầm hoặc không nhìn vào cửa thì prompt biến mất.
4. Nhấn E gọi `StartingDoor.interact()` qua cùng raycast/interactable contract đang dùng. Door khóa input tương tác, phát SFX `door_open`, rồi Tween bản lề và panel collision.
5. Chỉ khi Tween hoàn tất, StartingDoor gọi `GameFlow.start_mission()`. Controller khởi tạo objective đầu tiên, bật guard/stealth/noise, hiện mission HUD và để GameFlow vào `PLAYING`.
6. Restart vẫn tải lại scene Museum; scene mới bắt đầu ở `PREPARATION` với cửa đóng và objective chưa khởi tạo. Pause/resume trong preparation trở lại đúng state đó.
7. Khi objective `reach_restricted` active, `RestrictedAreaIndicator` lắng nghe `ObjectiveManager` và dùng player camera cùng waypoint trong `MuseumWings` để cập nhật mũi tên hướng và khoảng cách; indicator ẩn ở các state objective khác.
8. Trong Objective 5 (`escape`), `MainExitIndicator` dùng cùng script wayfinding và lấy waypoint từ node `StartingDoor` ở lối vào chính phía Tây `(-20, 0.225, 0)`. `ExitTrigger` phía trong chỉ hoàn tất Objective 4 (`reach_exit`); khi Objective 5 active và player đi ra phía ngoài (`is_player_outside()`), `PlayerInteractor` gọi `StartingDoor.interact()` bằng E mới hoàn tất Objective 5, gọi `StealthDirector.finish_level()` và bắt đầu WIN.

`StartingDoor` và `ExitDoor` là hai cơ chế tách biệt; `ExitDoor` giữ nguyên hành vi hiện tại và không bị gộp với `StartingDoor`.

```mermaid
sequenceDiagram
    participant P as project.godot
    participant M as MainMenu
    participant C as LevelCatalog
    participant S as Map Scene
    P->>M: mở main scene
    M->>C: đọc LEVELS
    C-->>M: id, title, scene, optional test_scene
    M->>S: change_scene_to_file(scene)
    S->>S: đăng ký systems/groups và kết nối signal
```

## Player movement → noise → guard investigation

1. `FirstPersonPlayer` đọc input, cập nhật crouch/stamina và di chuyển.
2. `PlayerNoise` theo dõi khoảng cách stride khi player ở trên sàn; đứng yên, trên không hoặc teleport không tạo bước chân. Crouch phát WALK nhỏ; đi bộ/chạy dùng preset noise tương ứng.
3. `NoiseSystem.emit_noise()` tạo event có id/timestamp/radius/lifetime rồi gửi tới mọi `noise_listener`.
4. `GuardHearing` lọc event trùng, stale, ngoài tầm hoặc bị tường giảm; nếu nghe được, báo vị trí ước lượng (không nhất thiết chính xác) qua `Guard.hear_noise()`.
5. `Guard.build_perception()` tạo `GuardPerception`. Nếu đang PATROL và không có ưu tiên cao hơn, `GuardStateMachine` chuyển sang INVESTIGATE tại noise estimate.

## Guard vision → suspicion/alert → chase

1. `GuardVision` kiểm tra player points, tầm, FOV và raycast obstruction; detection meter tăng khi nhìn thấy và giảm sau thời gian mất sight.
2. Awareness SUSPICIOUS/ALERTED và last known position được dùng trong snapshot perception.
3. `GuardStateMachine` ưu tiên sighting xác nhận trước; xác nhận chuyển PATROL/INVESTIGATE sang CHASE. Sighting đáng ngờ khi PATROL có thể chuyển INVESTIGATE; noise chỉ được xét sau sighting.
4. Khi mất sight quá thời gian chase window, state CHASE có thể chuyển INVESTIGATE. Guard thực hiện di chuyển qua navmesh.
5. `StealthDirector` tổng hợp status HUD; chỉ bắt player nếu guard đang CHASE, vẫn nhìn thấy player và đủ gần catch distance.
6. Trước khi xử lý hoặc áp dụng velocity do avoidance trả về, Guard xác nhận vẫn ở trong scene tree và physics body còn thuộc physics space. Callback tới muộn sau khi tháo/free scene sẽ không gọi `move_and_slide()`. Trong Museum PREPARATION, Guard vẫn ở trong tree nhưng process mode bị disable (và body có thể chưa có physics space), khác với việc Guard bị giải phóng khỏi scene.

## Player interact → objective → HUD

1. `PlayerInteractor` raycast từ camera, chặn bởi vật cản, tìm `Interactable` trong reach và cập nhật focus. Trong `PREPARATION`, chỉ interactable được đánh dấu `available_during_preparation` mới được đưa ra prompt/nhận E.
2. Nhấn/giữ E kiểm tra `can_interact()`; khi đạt điều kiện gọi `interact()`.
3. Các feature như `ObjectiveTrigger`, `AccessCard` hoặc `ExitDoor` thực hiện hành động và gọi `ObjectiveManager.complete()` hoặc phát signal riêng.
4. `ObjectiveManager` cập nhật state và phát objective signals; `ObjectiveHud` nhận thông tin, cập nhật checklist/prompt/message.
5. Nếu tất cả mục tiêu bắt buộc đã hoàn tất, `level_completed` được phát; `GameFlow` chuyển sang WIN. Objective đồ thị có thể có nhiều active objectives và optional objectives không chặn hoàn thành.

## Caught → respawn / map-specific reset

1. Guard trong CHASE nhìn thấy player ở khoảng cách catch → `StealthDirector` phát `player_caught`, freeze actors và chuyển status CAUGHT.
2. `GameFlow` chuyển state sang CAUGHT; sau reset delay, `StealthDirector.reset_level()` đưa player về spawn và guard về điểm bắt đầu, xóa detection/suspicion rồi phát `level_reset`.
3. `CheckpointManager` khôi phục các node trong `checkpoint_state`, objective progress và guard snapshots hợp lệ theo checkpoint policy hiện tại.
4. `GameFlow.caught_reset_state` chọn state tiếp theo: mặc định PLAYING để giữ respawn behavior hiện có; Museum Heist cấu hình PREPARATION.
5. Khi Museum Heist trở lại PREPARATION, `MissionStartController` thực hiện reset lượt tập trung: đưa player về spawn ban đầu, đóng StartingDoor và khôi phục collision, xóa objective progress/noise, trả AccessCard và khóa lại StaffDoor/ExitDoor, rồi ẩn mission HUD. Guards, stealth và noise bị vô hiệu hóa.
6. Người chơi phải tương tác StartingDoor bằng E lần nữa; chỉ khi Tween hoàn tất mới chạy lại `GameFlow.start_mission()` và bật mission systems. Các map khác tiếp tục dùng respawn/checkpoint flow mặc định.

```mermaid
sequenceDiagram
    participant G as Guard/GuardVision
    participant D as StealthDirector
    participant F as GameFlow
    participant C as CheckpointManager
    participant M as MuseumMissionStart
    participant S as StartingDoor
    G->>D: đang chase + nhìn thấy + gần player
    D->>F: player_caught
    D->>D: freeze actors, đợi reset_delay
    D->>C: level_reset
    C->>C: restore checkpoint_state, objectives, guards
    D->>F: level_reset
    F->>M: CAUGHT → PREPARATION (Museum)
    M->>M: reset player, door, objectives, card, access/exit, HUD
    S->>F: E → Tween finished → start_mission()
    F->>M: PREPARATION → PLAYING
```

## Objective → exit → WIN

1. Trigger/pickup hoàn thành objective qua `ObjectiveManager`.
2. `ExitDoor` từ chối nếu objective/card/extra objective/power/unlock chưa thỏa; walk-through exits còn kiểm tra trigger khi player đi qua.
3. Khi thoát hợp lệ, exit hoàn tất escape objective và gọi `StealthDirector.finish_level()` để đóng băng actors/đặt ESCAPED.
4. `ObjectiveManager.level_completed` được `GameFlow` xử lý để vào WIN; UI của map có thể cung cấp result lines qua `MapHudProvider`.
5. Nút Play Again tải lại scene hiện tại; Restart cũng reload scene hiện tại. Nút Main Menu tải `shared/scenes/ui/main_menu.tscn`.

**Museum Heist:** PlayerInteractor dùng ray layer 1 để dừng tại tường/vật cản rồi ray layer interactable để tìm `ExitDoor`; collider tương tác nằm phía trong mặt SouthWall để tia từ lobby chạm được. Chuỗi `enter_library` → `reach_restricted` → `take_card` → `reach_exit` phải tiến tới `escape` ACTIVE trước khi dùng E để vào WIN. RestrictedAreaIndicator chỉ hiện khi `reach_restricted` active và chỉ tới archive. Guard navigation được bake từ source groups NavigationRegion3D và MuseumDecor (bao gồm child MuseumWings); AABB có đủ độ cao divider nhưng không bake walkable top surfaces. Footprint display case được carve khỏi mesh, còn wing dividers/cabinet/shelves cung cấp room layout và collision. Hiding spots trông về props tĩnh thuộc `museum_hiding_cover`, không cấp tàng hình nếu LOS vẫn thông. Không áp dụng sơ đồ route/puzzle của Expanded Library sang Museum. K17 có mission controller/exit logic riêng; đọc `maps/intelligence/scripts/` khi task chạm vào flow của K17.
