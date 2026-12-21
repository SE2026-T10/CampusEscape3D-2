# Museum Heist

Museum Heist là map bảo tàng graybox có thể chơi, được đăng ký trong `LevelCatalog` và dùng chung player/guard/objectives/stealth systems của dự án. Không gian bên trong rộng khoảng 60 × 44 m và nối lobby với Historical/Ancient Gallery, Restricted Corridor/Archive và Security Area. Chuỗi nhiệm vụ tuyến tính: vào sảnh, tới khu vực hạn chế, lấy thẻ nhân viên, tới vùng cửa thoát, rồi đi ra phía ngoài cửa chính (`StartingDoor`) và nhấn E để thắng.

## Trạng thái hiện tại

- `scenes/museum_heist.tscn`: scene chính; giữ nguyên player, objective, stealth, menu và guard flow.
- `scenes/museum_wings.tscn`: các wing room, wall divider/collision, finish sàn, ceiling, signage, props và năm hiding spots bổ sung; scene là child của `MuseumDecor` để static colliders thuộc navmesh source group hiện có.
- `scenes/props/museum_welcome_sign.tscn`: plaque 3D gỗ tối/viền đồng, hai dòng chữ serif và đèn ấm; đặt trên cửa vào, không có collision.
- `scripts/restricted_area_indicator.gd`: HUD map-local hiển thị mũi tên và khoảng cách tới archive chỉ khi objective restricted-area đang active.
- `ObjectiveHud/MainExitIndicator` dùng cùng script để chỉ tới global position của `StartingDoor` ở lối vào chính phía Tây `(-20, 0.225, 0)` trong Objective 5; `ExitTrigger` phía trong chỉ hoàn tất Objective 4 và không thắng. `StartingDoor` chỉ cho phép thoát khi Objective 5 active và người chơi đứng phía ngoài cửa chính rồi nhấn E; `ExitDoor` giữ nguyên độc lập.
- `scenes/starting_door.tscn`, `scripts/starting_door.gd`, `scripts/mission_start_controller.gd`: cửa vào đóng lúc tải map; E chạy Tween, sau đó GameFlow mới bắt đầu mission và controller kích hoạt gameplay.
- Preparation area: landing đá 7.2 × 18 m có floor collider khớp mesh, hai tường biên bên và một tường sau bằng đá; lối vào phía trước vẫn mở.
- `scenes/props/`: các prop có thể tái sử dụng gồm display case, bust, pedestal, hai painting, reception/security desks, bench, planter, archive shelf, rope barrier và decorative column.
- Artwork: năm tranh tạo thành diptych ở Historical Gallery và triptych ở Ancient Gallery; tượng Terpsichore của Canova được tái sử dụng từ ISG Museum kèm nhãn triển lãm. Các tác phẩm mới không có collider.
- Ancient Gallery display case also presents a scaled Poly Haven pocket watch from the ISG Museum asset library; it adds no collision or interaction.
- `assets/`: resource bảo tàng tổ chức theo model, material, texture và prop wrapper. Xem [`ASSET_GUIDE.md`](ASSET_GUIDE.md) để tra các asset lấy từ ISG Museum, lý do chọn và giấy phép.
- Added visual reuse: imported modern abstract bust, small museum display case, Turner Venice artwork, and marble/dark-wood presets.
- Five guards now use the Museum-local articulated low-poly security model and Mixamo animation library while preserving the shared guard controller and patrol routes.
- Reception, archive shelving, potted plants, ceiling lamps and visual security cameras add richer exhibition and security details without adding gameplay camera rules.
- Vật liệu và hình học prop được tạo từ primitive mesh/`StandardMaterial3D`; ghế nhân viên tái sử dụng scene ghế dùng chung, không thêm dependency lên asset của map khác.
- `resources/museum_navmesh.tres`: navmesh được bake từ static collider sources của `NavigationRegion3D` và `MuseumDecor` (bao gồm child `MuseumWings`); bounds ngang khớp khu trong nhà 60 × 44 m, còn bounds đứng đủ cao cho divider nhưng thấp hơn mặt trên của chúng để guard không đi trên tường. Footprint display case được carve để guard đi vòng quanh tủ. Tránh runtime obstacle riêng của display case để không xung đột với route đã bake.
- `tools/bake_navigation.tscn` / `tools/bake_navigation.gd`: công cụ rebuild mesh sau khi đổi collision/layout; chạy `godot --headless --path . res://maps/museum/tools/bake_navigation.tscn`.
- `tests/museum_heist_tests.gd`: regression cho preparation/StartingDoor, nền và biên vật lý của khu chuẩn bị, activation/reset, route từ cửa vào tới WIN với input thật, navmesh/path patrol-investigate-chase và luồng ExitDoor từ khóa tới WIN.
- Hiding locations: chín điểm nấp tương tác bằng E, gồm bốn điểm hiện có và năm điểm mới ở Historical Gallery, Ancient Gallery và Archive; E lần hai thoát. Mỗi điểm mới được bố trí phía sau exhibit/cabinet có collider, guard expanded-security vẫn kiểm tra LOS và vị trí nghi ngờ.
- HUD: stealth banner đã phân biệt SAFE/HIDDEN/SUSPICIOUS/DETECTED và objective panel có khung/brass border; interaction prompt vẫn dùng `[E] ...` chung.
- `docs/MUSEUM_HEIST.md`: room layout, prop footprint, hiding cover, collision/vision, navigation limitation và trạng thái kiểm thử.

## Hướng phát triển

- Rebake navmesh sau thay đổi collision/layout; chạy regression suite và playtest patrol/investigate/chase quanh chướng ngại vật.
- Kiểm tra bằng playtest rằng bậc ngoài cửa, góc mở cánh cửa và khoảng trống đi qua phù hợp với góc nhìn thứ nhất.
- Kiểm tra hình ảnh, tỷ lệ, collision, vision rays và các lối đi trong Godot từ góc nhìn thứ nhất.
- Kiểm tra playtest thủ công toàn bộ map trước khi thêm camera, vault, puzzle hoặc nhiều exit mới.
