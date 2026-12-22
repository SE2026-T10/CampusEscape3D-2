# Campus Escape 3D · Giai đoạn 1

## Nghiệm thu cục bộ trên `hgmanh-work`

Mốc mã nguồn kiểm thử là `99b0a72`. Đợt này sửa hướng dẫn phím F của K17, thêm thao tác xoay góc nhìn bằng chuột vào phần hướng dẫn chung và đồng nhất nhãn thời gian, kết quả, chơi lại. Phần dịch dùng chung cho menu, giao diện, bản đồ nhỏ K17 và hội thoại ISG có 574 mục. Các câu trả lời, mã vật phẩm và điều kiện nhiệm vụ vẫn dùng dữ liệu gốc.

Khi trình duyệt nhả chuột lúc chuyển thẻ, bảng Tab tự ẩn. Khi trở lại, người chơi có thể nhấp vào màn chơi để lấy lại điều khiển. Nếu đang tạm dừng, chọn **Tiếp tục** trước.

| Kiểm tra | Kết quả |
| --- | --- |
| Cấu trúc, script và giao diện tích hợp map | 1.139 tham chiếu hợp lệ. 421 script biên dịch. Map Contract đạt. |
| Bộ kiểm thử tích hợp | `All tests passed` trên `99b0a72`, sau khi hoàn tất thay đổi về khóa chuột. |
| QA Flow và Map Flow | 20/20 và 282/282. Map Flow tải 48 scene trong ba chu kỳ, gồm các bài kiểm tra hướng dẫn chuột và phím riêng. |
| Bố cục bảng Tab | K17 và ISG đạt cả ba kích thước vùng vẽ 1024 × 768, 1280 × 720 và 1920 × 1080. Bảng nằm trong vùng vẽ, không che bảng trạng thái và tự ẩn khi thả Tab. |
| K17 và ISG Museum | K17 V7 đạt 54/54. ISG hợp đồng 67/67, biến thể 75/75, quầy dịch vụ 44/44. |
| Expanded Library | Hai lượt dựng lại đều khớp scene và navmesh. Bản PCK debug vào màn, chơi lại và về menu đủ ba chu kỳ khi các bài khác đang chạy. Không tái hiện `data.tree` trong các lượt này. |
| Web và Windows | Mỗi PCK có 284.489.004 byte, tải thành công 9/9 scene và đọc đúng 574/574 mục dịch. Toàn bộ thư mục Web có 324.338.380 byte, Windows có 393.616.684 byte. |
| Bản Web qua HTTP | 6/6 lựa chọn phát hành đạt ở 1280 × 720. Đã thử Tab, tạm dừng, tiếp tục, chuyển thẻ, quay lại và nhấp để khóa chuột. Các lượt đạt có console sạch. |

K17 đạt trên Edge. Expanded Library, ISG Museum, Museum Heist, Morning Grocery và màn hướng dẫn đạt trên Chrome. Một số lượt tự động đầu tiên trên Edge hết thời gian chờ DevTools. Morning Grocery cần thêm thời gian chờ khi tạm dừng trong lượt tự động đầu trên Chrome. Lượt chạy lại xác nhận khóa chuột được nhả khi tạm dừng và khi đổi thẻ.

Trên Windows, các lượt đã xác nhận đều mở màn, chơi lại và trở về menu. Expanded Library, K17, ISG và Museum Heist dùng bản phát hành trước thay đổi dành riêng cho Web. Morning Grocery và màn hướng dẫn dùng bản phát hành cuối. Một số lượt gửi phím ở bản debug Expanded Library không tới bước về menu. Phép thử trực tiếp trên PCK debug xác nhận ba chu kỳ chuyển scene độc lập với công cụ gửi phím cửa sổ.

Ảnh kiểm tra gồm [menu phát hành](images/web-menu.png), [HUD và bảng phím K17 trên Web](images/web-k17-controls.png), [Expanded Library khi quay lại thẻ trình duyệt](images/web-library-refocus.png), [ISG ở 1024 × 768](images/layout-isg-1024x768.png) và [K17 ở 1920 × 1080](images/layout-k17-1920x1080.png). Tất cả ảnh kết quả ở bảng bên dưới được chụp lại ở 1280 × 720 bằng kịch bản thiết lập từng trạng thái.

Các bản phát hành và log cuối nằm trong `.local/phase1-release/closure/final-check/`. Các lần xuất đầu gặp lỗi ghi tệp Godot trong thư mục tạm của sandbox. Lần xuất dùng thư mục tạm trong workspace hoàn tất và đã qua kiểm tra PCK từ thư mục trống. Giai đoạn này được lưu bằng commit cục bộ. CI GitHub sẽ chạy trong đợt review chung.

## Mốc kiểm tra ban đầu

Đợt kiểm tra ngày 21–22/12/2026 trên nhánh `hgmanh-work`, nền `533003b`. Dùng Godot 4.7.2 Stable, renderer Compatibility và template phát hành cùng phiên bản.

## Thay đổi người chơi thấy được

- Menu phát hành có 5 nhiệm vụ theo thứ tự Expanded Library, K17, ISG Museum, Museum Heist và Morning Grocery. **Hướng dẫn chơi** nằm riêng bên dưới. Bản phát triển có thêm hai lựa chọn thử nghiệm K17 và ISG. Hai scene thử nghiệm vẫn nằm trong gói tài nguyên và bị ẩn ở menu phát hành.
- Giao diện dùng tiếng Việt cho phần chọn màn, cài đặt, tạm dừng, mục tiêu, hành động, phản hồi, nhật ký, phụ đề âm thanh và kết quả. Tên riêng và chữ trang trí trong môi trường được giữ lại. Các bản dịch áp dụng khi hiển thị để giữ nguyên mã vật phẩm và dữ kiện dùng trong câu đố.
- Danh mục `shared/localization/common.vi.po` có 480 mục dịch ngoài phần tiêu đề. Không phát hiện khóa trùng, bản dịch trống hay sai số lượng và kiểu tham số định dạng. Đọc lại từng khóa qua TranslationServer trên mỗi PCK trong thư mục trống cho kết quả 480/480 ở cả hai bản với ngôn ngữ vi. `shared/scripts/ui/gameplay_text.gd` xử lý các câu mà màn chơi đã ghép với tên đồ vật, số lượng hoặc thời gian.
- Phông viết tay của Expanded Library có phông dự phòng cho dấu tiếng Việt. Phông riêng `CampusUISymbols.ttf` chứa 13 ký hiệu hình học tự vẽ, gồm các mũi tên, dấu tích và phím xóa. Web có thể hiển thị các ký hiệu này ngay cả khi trình duyệt không cung cấp phông hệ thống.
- K17 hiển thị đường thoát một lần trên màn kết quả, dùng chú thích dễ đọc trên bản đồ nhỏ và bỏ thao tác khởi tạo bộ che khuất hình ảnh mà template Web không hỗ trợ. Museum Heist hiển thị kết quả theo mục tiêu thẻ nhân viên của chính màn đó.
- Khi tạm dừng hoặc kết thúc, giao diện chung ẩn các bảng trạng thái đang hiển thị. Khi chơi tiếp, chỉ các bảng đã ẩn mới được khôi phục. Trên Web, nhấp vào màn chơi để điều khiển góc nhìn sau khi tải hoặc tiếp tục.

## Phím điều khiển

Dùng **WASD** di chuyển, **Shift** chạy, **C/Ctrl** cúi, **E** tương tác và **Esc/P** tạm dừng. Trên trình duyệt có thể dùng **P** khi trình duyệt giữ phím Esc để nhả chuột. Giữ **Tab** trong lúc chơi để hiện hướng dẫn của màn hiện tại, thả để ẩn. Trong menu, Tab di chuyển tiêu điểm giữa các nút. Bảng phím ẩn khi mất tiêu điểm và nhường thao tác cho hộp thoại, nhật ký hoặc bàn phím nhập mã.

| Màn | Thao tác riêng |
| --- | --- |
| Expanded Library | **1–3** chọn ô đồ, **F** dùng hoặc ném, **J** xem nhật ký, **K** thu gọn hoặc mở danh sách nhiệm vụ. |
| K17 | Giữ **E** cho thao tác cần thời gian. **M** bật/tắt bản đồ, **J** nhật ký, **1–3** chọn đồ, **F** ném chai. **V** điều khiển camera B1 khi có quyền. |
| ISG Museum | **K** mở/đóng hồ sơ sau khi nhận nhiệm vụ, **←/→** lật trang, **M** mở bản đồ đã lưu, **V** xem vé đã nhận, **Q** đặt tranh T2, giữ **E** mở ngăn. **F** không mở hồ sơ. |
| Museum Heist | **E** mở cửa vào để bắt đầu. Giữ Tab khi đã vào trạng thái chơi. |
| Morning Grocery | **1–3** chọn ô đồ, **F** dùng hoặc ném, **J** xem nhật ký. |
| Hướng dẫn chơi | Dùng bộ phím chung để làm quen với di chuyển, lấy thẻ và mở lối thoát. |

## Ảnh kết quả

19 ảnh 1280 × 720 được chụp trong Godot bằng kịch bản đưa scene tới từng trạng thái và kiểm tra sau khi bị bắt. Thời gian gần 0 trong ảnh do kịch bản thiết lập tiến độ trực tiếp. Các ảnh minh họa giao diện, còn kiểm thử đi lại và tương tác nằm trong bộ tích hợp. Trạng thái bị bắt có cơ chế phục hồi riêng ở từng màn.

| Màn | Thành công | Bị bắt hoặc thất bại | Trạng thái tiếp theo |
| --- | --- | --- | --- |
| Expanded Library | [Thoát với bản thảo](images/expanded_library-win.png) | [Bị bắt](images/expanded_library-fail.png) | Trở lại điểm lưu. |
| K17 | [Bàn giao](images/intelligence_k17-win.png) | [Hết giờ](images/intelligence_k17-fail.png) · [Bị bắt](images/intelligence_k17-caught.png) | Hết giờ có lựa chọn thử lại. Bị bắt trở về điểm lưu. |
| ISG Museum | [Đủ hiện vật](images/isg_museum-win.png) | [Thiếu hiện vật](images/isg_museum-fail.png) · [Chưa nhận hợp đồng](images/isg_museum-unassigned.png) · [Bị bắt](images/isg_museum-caught.png) | Người chơi chọn chơi lại hoặc về menu. |
| Museum Heist | [Thoát với thẻ](images/museum-win.png) | [Bị bắt](images/museum-fail.png) | Trở về bước chuẩn bị ở cửa vào. |
| Morning Grocery | [Lấy đủ hàng](images/grocery_morning-win.png) | [Bị bắt](images/grocery_morning-fail.png) | Trở về lối vào, danh sách đồ lấy được về 0. |
| Hướng dẫn chơi | [Thoát thư viện](images/library_tutorial-win.png) | [Bị bắt](images/library_tutorial-fail.png) | Quay lại chơi. |
| K17 thử nghiệm | [Bàn giao](images/intelligence_k17_test-win.png) | [Hết giờ](images/intelligence_k17_test-fail.png) | Không có lính gác. |
| ISG thử nghiệm | [Đủ hiện vật](images/isg_museum_test-win.png) | [Thiếu hiện vật](images/isg_museum_test-fail.png) | Không có bảo vệ tuần tra. |

## Kiểm tra kỹ thuật

| Phạm vi | Kết quả |
| --- | --- |
| Cấu trúc và mã | 1.139 tham chiếu tài nguyên và 421 script hợp lệ. Kiểm tra giao diện giữa bản đồ và HUD chung đạt. |
| Luồng chơi và chuyển màn | `qa_flow` đạt 20/20. `map_flow` đạt 266/266 qua 48 lượt tải trong 3 chu kỳ, gồm cả hai biến thể thử nghiệm. |
| ISG Museum | Hợp đồng đạt 67/67, bốn biến thể đạt 75/75, quầy dịch vụ đạt 44/44. Bao gồm kiểm tra phím K và việc F không còn mở hồ sơ. |
| Expanded Library | Dựng lại hai lần độc lập trong bản sao kiểm thử. Cả hai lần scene và navmesh đều đạt đối chiếu. Ba đường thoát qua sảnh, bến hàng và lối ngầm đều có bài kiểm thử. |
| HUD Expanded Library | Đạt 16 tổ hợp của 1024 × 768, 1280 × 720, 1920 × 1080 và 2560 × 1440 với bốn tỉ lệ giao diện từ 90 đến 125%. Có kiểm tra truy cập toàn bộ trang nhật ký. |
| Tích hợp | `tests/test_scene.tscn` báo `All tests passed`. Các bài kiểm tra chữ hiển thị đã chuyển sang kỳ vọng tiếng Việt, vẫn giữ các kiểm tra trạng thái và điều kiện hoàn thành. |
| Đóng gói | `check_pack.gd` tải được 9/9 scene trên mỗi gói, gồm menu, sáu màn và hai biến thể thử nghiệm. Các tệp phát triển thuộc danh sách kiểm tra đã được loại. |

Công cụ dựng Expanded Library dùng chính trình Python đang chạy. Khi so scene, chỉ phần ma trận hướng của `Guards/GuardLobby` được phép sai số tuyệt đối tối đa 0,0000001 cho mỗi thành phần do làm tròn số thực. Tọa độ của lính này vẫn phải khớp. Không đổi đường đi, điều kiện thắng, chỉ số phát hiện hay quy tắc thất bại của các màn.

## Bản phát hành cục bộ

| Bản | Tệp chứa tài nguyên | Dung lượng toàn bộ thư mục |
| --- | ---: | ---: |
| Web | 284.477.164 byte | 324.326.540 byte (309,30 MiB) |
| Windows x64 | 284.477.164 byte | 393.604.844 byte (375,37 MiB) |

Số liệu trên tính cho toàn game trước khi nén truyền tải. Dung lượng PCK không biểu thị RAM hay VRAM trong khi chơi. Tệp EXE cần đặt cạnh PCK cùng tên. Bản Web cần máy chủ HTTP.

Trên Windows, kịch bản chỉ gửi thao tác bàn phím đến cửa sổ EXE vừa tạo. Ở các lượt xác nhận cuối, cả sáu lựa chọn đều nạp đúng scene, chơi lại, trở về menu và thoát bình thường. Mỗi log ghi hai lần nạp scene đích và hai lần nạp menu, gồm cả lần khởi động. Ảnh kết quả trong báo cáo lấy từ Godot vì việc chụp cửa sổ EXE chạy ngoài màn hình trả về một màu xám.

Trong lượt chạy đồng thời với Web và bộ tích hợp, Expanded Library ghi lỗi `Parameter "data.tree" is null` sau khi tải lại. Công cụ kiểm thử chạm giới hạn chờ đóng ứng dụng. Lượt chạy tách riêng sau khi các bài khác kết thúc ghi nhận hai lần nạp Expanded Library, hai lần nạp menu, mã thoát 0 và không có lỗi. Chưa xác định nguyên nhân của lần lỗi đầu. Nếu lỗi tái hiện, cần lấy ngăn xếp gọi trên bản debug tại thời điểm bấm chơi lại và rời scene.

Trên Web, dùng Edge với hồ sơ tạm và máy chủ HTTP nội bộ. Kiểm tra các lựa chọn bằng phím mũi tên và Enter, nhấp để khóa chuột, giữ và thả Tab, tạm dừng rồi tiếp tục. Với Museum Heist, mở cửa bằng E trước khi kiểm tra Tab. Với Expanded Library, kiểm tra thêm chuyển thẻ trình duyệt, nhấp để lấy lại chuột, chơi lại và quay về menu. Cả sáu phiên đều có nhật ký console sạch. Morning Grocery cần thử lại thao tác nhấp sau khi giao diện tạm dừng đóng xong. Lượt sau đã nhận chuột. Phần kiểm tra hồ sơ sau khi nhận hợp đồng và các câu hỏi nhận vé được chạy trong Godot.

## Cách kiểm tra lại

Các lệnh dưới đây chạy từ thư mục gốc với Godot 4.7.2 và Python 3 trong PATH. Nếu dùng tệp thực thi riêng, thay lệnh godot bằng đường dẫn tương ứng và đặt biến môi trường GODOT cho công cụ Python. Khi chạy nhiều bộ kiểm tra cùng lúc, dùng thư mục dữ liệu người chơi riêng cho mỗi lượt.

```powershell
python -B tools/ci/check_layout.py
godot --headless --path . --script res://tools/ci/check_scripts.gd
godot --headless --path . --script res://tools/ci/check_map_contract.gd
godot --headless --path . --script res://tools/qa_flow.gd
godot --headless --path . --script res://tools/map_flow.gd
godot --headless --path . --fixed-fps 60 --audio-driver Dummy res://tests/test_scene.tscn
godot --headless --path . --script res://maps/isg_museum/tools/verify_contract.gd
godot --headless --path . --script res://maps/isg_museum/tools/verify_contract_variants.gd
godot --headless --path . --script res://maps/isg_museum/tools/verify_service.gd
python maps/library/tools/rebuild_level.py --check
```

Các phép thử tăng tốc dùng bước thời gian cố định để kiểm tra logic. Không dùng thời gian của chúng để đánh giá FPS. Lần chạy tích hợp cuối bắt đầu trước khi bổ sung 25 mục từ vựng cuối vào danh mục. Bảng dịch mới được kiểm tra trực tiếp trong các bản xuất. Khi dựng thử navmesh, Godot có cảnh báo làm tròn thông số tác nhân theo kích thước ô. Đợt này không thay đổi thông số điều hướng. Các kiểm tra bố cục, hành vi và đóng gói không thay thế việc chơi thủ công mọi nhánh hội thoại trên từng nền tảng.

Bản dựng nằm trong `.local/phase1-release/build/windows/` và `.local/phase1-release/build/web/`. Log cùng các ảnh Web bổ sung nằm dưới `.local/phase1-release/`. Các đường dẫn này chỉ có trên máy kiểm thử.
