# ISG Museum V2 — Kiến trúc sân vườn

Đối chứng B2 tại `bfc243d`. Bản trước tối ưu texture tại `61b66ae`, đợt tối ưu A tại `671516b`. Ảnh và số đo ban đầu nằm trong `.local/venetian-night-v2/baseline/`.

## Ảnh đối chiếu

Ảnh B2 ở trái, đợt C ở phải. Ảnh gốc render từ hai PCK ở 1280 × 720 bằng GL Compatibility.

- [Sân tầng 1](images/arcade.jpg)
- [Lan can tầng 2](images/balustrade.jpg)
- [Hành lang bên](images/hall.jpg)
- [Đài phun](images/fountain.jpg)

Gờ cột và viền vòm dùng đá ngà. Hai cầu thang có viền mũi bậc bằng đá và nẹp tay vịn bằng gỗ. Khung mái giữ vật liệu than và một dầm đỉnh. Đài có viền đá và shader nước thủ tục. Lá và cây thấp được lùi vào mép vườn.

## Kết quả

PCK Web tăng từ **207.828.620** lên **208.535.700 byte**, thêm **0,67 MiB**. Kiểm tra PCK và dựng lại môi trường đạt chín scene. Kiểm kê hai PCK xác nhận 492 collider trùng khớp và hai nhóm mesh dùng chung của #68 vẫn có đủ 40 cột và 16 cụm con tiện.

Trung vị của ba lượt sau khi làm nóng ở mỗi góc trên RTX 3050 Laptop. Một số tác vụ kiểm thử chạy cùng lúc, nên chỉ dùng số liệu làm chỉ báo cục bộ.

| Góc | Median trước → sau (ms) | p95 trước → sau (ms) | Draw calls trước → sau |
|---|---:|---:|---:|
| Tầng 1 | 7,575 → 5,680 | 13,582 → 9,067 | 1.076 → 1.084 |
| Tầng 2 | 6,789 → 6,150 | 11,045 → 9,080 | 1.316 → 1.326 |
| Hành lang | 6,020 → 5,564 | 11,575 → 8,115 | 1.077 → 1.090 |
| Đài phun | 6,168 → 6,634 | 8,895 → 9,765 | 1.937 → 1.951 |

PCK, ảnh gốc, kiểm kê va chạm và log lưu dưới `.local/venetian-night-v2/stage-c/`. Godot ghi cảnh báo dọn tài nguyên lúc thoát ở cả hai lần đo.

Kiểm tra bảng màu sân vườn đạt 47/47. Kiểm tra Post-B đạt 31/31, gồm mối nối vòm, ray qua lan can, ngưỡng cửa và đường đi của bảo vệ. Cả hai chế độ ISG đã mở từ menu trên Edge qua HTTP. Đây là kiểm tra tải và hiển thị bản Web.

Mười mục navmesh trong PCK có cùng hash và kích thước. Kiểm tra bảng màu sân vườn đạt 47/47. Edge báo lỗi pointer lock khi đóng lượt tự động ở cả hai chế độ. Ảnh chụp xác nhận cả hai map đã tải.

Kiểm tra vật lý trên PCK cuối đạt ở cả hai chế độ. Bài kiểm tra dùng ray qua bốn lối vào sân, ray ở độ cao người cúi qua tường thấp và ray kiểm tra mặt dốc va chạm của bốn nhịp cầu thang. Kiểm tra đi qua ngưỡng cửa tầng 2 dùng nhân vật thật trong bộ Post-B.

Runner toàn dự án hoàn tất với một lỗi `[expanded-hud] Navigation never became ready.` ở Expanded Library. Kết quả đầy đủ nằm trong `.local/venetian-night-v2/stage-c/integration-final.log`.

Kiểm tra vật lý trên PCK cuối đạt ở cả hai chế độ. Bài kiểm tra dùng ray qua bốn lối vào sân, ray ở độ cao người cúi qua tường thấp và ray kiểm tra mặt dốc va chạm của bốn nhịp cầu thang. Kiểm tra đi qua ngưỡng cửa tầng 2 dùng nhân vật thật trong bộ Post-B.

Chạy riêng bộ kiểm tra Expanded HUD cho kết quả đạt.

## Giai đoạn D · Nội thất

Đối chứng là PCK của commit `22814ed`. Mỗi ảnh đối chiếu đặt C bên trái và D bên phải. Ảnh gốc ở 1280 × 720, cùng góc máy, ánh sáng B2 và GL Compatibility.

| Khu vực | Ảnh trước và sau |
|---|---|
| Ba phòng tranh | [A](images/stage-d/gallery-a.jpg) · [B](images/stage-d/gallery-b.jpg) · [C](images/stage-d/gallery-c.jpg) |
| Sảnh và tiếp đón | [Sảnh](images/stage-d/lobby.jpg) · [Dịch vụ](images/stage-d/service.jpg) |
| Tầng 1 | [Điêu khắc](images/stage-d/sculpture.jpg) · [Lịch sử](images/stage-d/history.jpg) · [Nhân viên](images/stage-d/staff.jpg) |
| Kho | [Kho phụ](images/stage-d/storage.jpg) · [Phục chế](images/stage-d/restoration.jpg) |

Phòng A dùng xanh rêu, B dùng xanh navy và C dùng đỏ rượu. Ba sàn parquet dùng chung texture với ba sắc độ. Lớp ốp và phào bám theo từng đoạn tường có thật, chừa ô cửa. Quầy tiếp đón có nẹp đồng trên gỗ óc chó. Hai ngăn hiện vật Lịch sử có lớp lót nhung.

Gói Web Godot 4.7.2 tăng từ **208.535.700** lên **208.549.732 byte**, thêm **14.032 byte** trước nén HTTP. Cả chín scene qua kiểm tra PCK và kiểm tra dựng lại. Hai chế độ ISG mở từ menu trên Edge qua HTTP. Khi đóng lượt tự động, Edge ghi lỗi pointer lock như ở đợt C.

Kiểm kê hai PCK xác nhận **510 collider** trùng với bản C, gồm 492 trong scene hình học, 8 trong scene hiện vật và 10 trong scene dịch vụ. Hai nhóm mesh dùng chung và **10 mục navmesh** cũng trùng khớp. T3 kích hoạt báo động đang bật khi mục tiêu hoàn thành. Gửi lại cùng sự kiện T3 giữ nguyên số báo động.

Tám bộ kiểm tra ISG đạt **361/361**. Kết quả gồm T1 để lại khung, T2 mang và tập kết, thao tác bàn tiếp đón, lịch và chìa khóa phòng nhân viên, cùng lối lấy dây trong kho. Chuỗi 18 ảnh từ camera di chuyển cho thấy ốp gỗ dừng ở mép cửa và các khung vẫn bám mặt tường. Nhãn nổi T1 vẫn bị che một phần từ một số góc, hiện tượng cũng thấy trong ảnh đối chứng C.

Runner tích hợp trả mã 0 và báo `All tests passed`. Ảnh gốc, PCK và nhật ký nằm trong `.local/venetian-night-v2/stage-d/`.

## Giai đoạn E · Ánh sáng ban đêm

Đối chứng là PCK của `b6ecbd3`. Ảnh D ở trái và E ở phải, cùng góc máy ở 1280 × 720 trong GL Compatibility.

| Khu vực | Ảnh đối chiếu |
|---|---|
| Phòng tranh | [A](images/stage-e/gallery-a.jpg) · [B](images/stage-e/gallery-b.jpg) · [C](images/stage-e/gallery-c.jpg) |
| Sảnh và chiếu nghỉ | [Sảnh](images/stage-e/lobby.jpg) · [Phòng đệm nam](images/stage-e/south-vestibule.jpg) · [Thang A](images/stage-e/stair-a.jpg) · [Thang B](images/stage-e/stair-b.jpg) |
| Tiếp đón và hiện vật | [Dịch vụ](images/stage-e/service.jpg) · [Điêu khắc](images/stage-e/sculpture.jpg) · [Lịch sử](images/stage-e/history.jpg) |
| Phòng phụ | [Nhân viên](images/stage-e/staff.jpg) · [Kho phụ](images/stage-e/storage.jpg) · [Phục chế](images/stage-e/restoration.jpg) |
| Sân trong | [Đối chiếu B2](images/stage-e/courtyard.jpg) |

Hai mươi đèn rọi bổ sung tạo vùng sáng cục bộ cho tranh, hiện vật, quầy tiếp đón, bản đồ, phòng nhân viên, dây thoát, bàn phục chế và các chiếu nghỉ. Phòng tranh B và kho phụ dùng ánh sáng mát hơn. Các đèn này dùng cấu hình chung của cả hai chế độ ISG và tắt bóng đổ. Ánh trăng và đèn sân dùng cấu hình B2. Nhãn T1 vẫn bị che một phần từ một số góc trong cả hai bản.

PCK tăng từ **208.549.732** lên **208.556.212 byte**, thêm **6.480 byte** trước nén HTTP. Bảng kê PCK chỉ ghi khác biệt ở cấu hình layout và scene chính chứa đèn. Tất cả mục tài nguyên hình học, collider đóng gói và navmesh trùng bản D. Kiểm tra dựng lại và kiểm tra PCK đạt cả chín scene. Hai chế độ ISG đã mở từ menu trên Edge qua HTTP. Edge ghi lỗi pointer lock khi kết thúc lượt tự động như ở đợt D.

### Đo hiệu năng

RTX 3050 Laptop, GL Compatibility 1280 × 720, tắt VSync. Thứ tự đo D–E–E–D. Mỗi lần mở đo ba lượt 150 khung hình sau khi làm nóng. Bảng lấy trung vị của sáu lượt cho mỗi bản. Các tác vụ kiểm tra khác chạy cùng thời điểm với lượt đo.

| Góc | Median D → E (ms) | p95 D → E (ms) | Draw calls D → E |
|---|---:|---:|---:|
| Phòng A | 1,978 → 2,830 | 3,098 → 4,222 | 126 → 126 |
| Phòng B | 2,435 → 2,275 | 3,367 → 3,645 | 279 → 279 |
| Dịch vụ | 2,096 → 1,846 | 3,163 → 3,240 | 112 → 112 |
| Sân trong | 3,941 → 4,438 | 5,293 → 6,582 | 1.174 → 1.174 |

Phép đo đối chiếu bật và tắt nhóm đèn trên cùng scene E dùng ba lượt 180 khung cho mỗi trạng thái. Phòng A đo **1,299 → 1,230 ms** ở median và **1,880 → 1,794 ms** ở p95. Sân trong đo **2,756 → 3,144 ms** ở median và **3,739 → 4,570 ms** ở p95. Mức tăng tại phòng A trong bảng trên không lặp lại ở phép đo xen kẽ.

Bảy bộ kiểm tra tập trung đạt **314/314**, gồm khung trống T1, tập kết T2, báo động phòng C, vé, phòng nhân viên, kho và ngưỡng cửa. Đối chiếu hai PCK cho thấy cả **541 trạng thái collider** trong mỗi chế độ ISG trùng khớp về hình dạng, transform, layer, mask và trạng thái bật.

Runner toàn dự án trả mã 0 và báo `All tests passed`. PCK, ảnh gốc và nhật ký lưu trong `.local/venetian-night-v2/stage-e/`.

## Giai đoạn F · Kiểm thử Web và nhãn T1

Nhãn T1 trước đây xoay theo camera trong khi nằm sát mặt tường. Khi nhìn xiên, một phần chữ xoay vào tường. Nhãn hiện nằm song song mặt tranh và cách 3 cm theo trục pháp tuyến của tranh. Kiểm tra độ sâu vẫn bật để vật cản thật che được nhãn.

Ảnh E ở trái và F ở phải, cùng góc máy ở 1280 × 720 từ PCK. [Chính diện](images/stage-f/t1-front.jpg) · [Xiên trái](images/stage-f/t1-left.jpg) · [Xiên phải](images/stage-f/t1-right.jpg).

Nhãn đủ hai ký tự trên WebGL của Edge ở cả hai góc xiên. [Edge nhìn xéo trái](images/stage-f/t1-edge-left.jpg) · [Edge nhìn xéo phải](images/stage-f/t1-edge-right.jpg).

Gói Web Godot 4.7.2 nạp đủ 9 scene và cả hai chế độ ISG mở từ menu gốc trên Edge qua HTTP. Dung lượng **208.556.180 byte**, giảm 32 byte so với E. Bảng kê xác nhận chỉ scene nhị phân của T1 thay đổi. Tài nguyên vật liệu, hình học bảo tàng và navmesh trong PCK giữ nguyên hash.

Bộ kiểm thử gameplay trong WebAssembly dùng một bản sao PCK có điểm khởi chạy kiểm thử cục bộ. Các mục của gói phát hành giữ nguyên từng byte. Các bài tự động dùng input giả lập và logic của game, với vòng render tắt để giảm tải khi chạy nhiều bài. Lượt kiểm tra menu và ảnh T1 dùng WebGL đang render. Gói Web phát hành được kiểm tra riêng, không chứa lớp kiểm thử.

**11/11 bộ đạt, 592/592 kiểm tra trong WebAssembly trên Edge.**

| Nhóm | Kết quả |
|---|---:|
| Nhận, hoàn thành và nhận lại hợp đồng, bốn biến thể | 113/113 |
| T1 khung trống và phản ứng của G6 | 49/49 |
| T2 mang, đặt, tập kết và qua thang A/B | 89/89 |
| Hiện vật và báo động phòng C | 32/32 |
| Nhân viên tiếp đón, vé và bản đồ | 31/31 |
| Phòng nhân viên, chìa khóa, kho phụ và dây thoát | 89/89 |
| Chế độ chỉnh map và vòng đời scene | 75/75 |
| Mặt bằng, vùng nấp, sân, cầu thang và tuần tra | 114/114 |

Lượt thao tác trên gói phát hành xác nhận Esc mở màn hình tạm dừng và trở lại game. Console Edge headless ghi lỗi pointer lock khi chuyển trạng thái chuột, và một số bài tự động ghi cảnh báo WebAudio hoặc dọn bộ nhớ lúc thoát. Kết quả pass/fail của gameplay lấy từ từng bài kiểm tra, riêng với cảnh báo console.

Runner toàn dự án trả mã 0 và báo `All tests passed`. Kiểm tra dựng lại môi trường và 12 bài xác minh riêng trên Godot headless cũng trả mã 0. PCK phát hành, bản PCK kiểm thử, script chạy, ảnh gốc và nhật ký được lưu dưới `.local/venetian-night-v2/stage-f/`.

## Giai đoạn G · Cây trang trí và ánh sáng lối đi

Bỏ hai cây sân, bốn cụm dương xỉ và chậu phòng dịch vụ. Chậu ở sảnh tiếp tục dùng bộ texture chung. Bản Web loại ba scene LOD cây, tài nguyên lá, dương xỉ và scene nguồn dẫn xuất của chậu. Các nguồn dựng còn trong dự án.

Dùng đèn hắt vàng cho bốn tượng và cửa chính, ánh xanh trắng nhẹ cho đài phun, tăng đèn sẵn có ở hai chiếu nghỉ và bổ sung đèn hành lang trên. Sau lượt đo đầu, bỏ hai đèn thử tầng dưới và dùng lại đèn lồng hiện có.

Ảnh F/G cùng góc ở 1280 × 720 nằm trong [thư mục ảnh](images/stage-g). Sáu góc bao gồm sân, hai hành lang, hai thang và cửa chính.

| Góc | F median / p95 (ms) | G median / p95 (ms) |
| --- | ---: | ---: |
| Sân | 3,812 / 8,289 | 4,170 / 7,798 |
| Hành lang dưới | 2,663 / 3,427 | 3,039 / 3,870 |
| Hành lang trên | 2,056 / 3,503 | 1,979 / 3,190 |

Các số liệu là trung vị của ba lượt 100 mẫu trong Godot Compatibility trên RTX 3050, với camera cố định. Sân dao động giữa các lượt. Hành lang dưới vẫn tăng khoảng 0,38 ms median sau khi bỏ cặp đèn thử.

Kiểm tra dựng lại cả chín scene đạt. Bộ kiểm tra môi trường đạt 96/97, gồm che tầm nhìn thực tại hàng rào và cúi nấp ở bốn bệ tượng. Kiểm tra khoảng cách giữa mặt gỗ và mặt sơn phòng tranh vẫn báo lỗi.

Web Godot 4.7.2 giảm từ 208.556.180 xuống 186.574.280 byte, tiết kiệm 21.981.900 byte (20,96 MiB, 10,54%). Mục cây, lá LOD và dương xỉ biến mất khỏi bảng kê PCK. Bộ chậu còn 13 mục nguồn/import khoảng 5,34 MiB cho cây sảnh. Trình kiểm tra PCK tải thành công cả chín scene.

Cả hai chế độ vào được từ menu Web trên Edge headless. Console ghi cảnh báo pointer lock khi vào màn trên Edge headless. Không phát hiện báo lỗi thiếu tài nguyên trong hai lượt mở màn.

## Giai do?n H � �nh s�ng n?i th?t

B?n d�n ch�m b? sung ? s?nh, �i�u kh?c, L?ch s? v� ph�ng nh�n vi�n. Ph�ng d?ch v? d�ng d�n tr?n s?n c�, kho ph? d�ng d�n c�ng v?, ph�ng nh�n vi�n gi? d�n b�n. ��n ch�m chi?u t?a t? c?m b�ng v� thay c�c d�n r?i ri�ng v�o hi?n v?t. Ba d�n h�nh lang d�ng c�ng cao d? v� cu?ng d? 2,0. ��n B d?ch t?i Z=15, d�n C t?i X=19.

[?nh d?i chi?u](images/stage-h) c� c�c g�c t?i ph�ng A, L?ch s?, d?ch v? v� s�n. ?nh t?t ngu?n s�ng d�n ch�m ? ph�ng A cho th?y d�n h�nh lang v?n t?o v�ng s�ng nh? tr�n tr?n. C�c ?nh 1280 � 720 c�n l?i n?m trong thu m?c k?t qu? local.

| G�c do | Tru?c, median / p95 (ms) | Sau, median / p95 (ms) |
| --- | ---: | ---: |
| Ph�ng A | 5,86 / 9,21 | 3,74 / 6,07 |
| L?ch s? | 6,18 / 9,01 | 7,85 / 15,04 |
| S�n | 10,72 / 16,82 | 9,00 / 12,14 |

M?i g�c l?y trung v? c?a ba lu?t, m?i lu?t 120 khung h�nh tr�n Godot Compatibility v� RTX 3050. C� ti?n tr�nh ki?m th? ch?y song song n�n ph�p do ch? mang t�nh tham kh?o. G�c L?ch s? tang p95 trong l?n do n�y.

Ki?m tra m�i tru?ng d?t 117/117, h?i quy v�m d?t 32/32, tuong t�c hi?n v?t d?t 32/32. G�i Web 180.454.896 byte t?i d? 9 scene. Hai ch? d? ISG v�o du?c t? menu Edge headless, v?i c?nh b�o kh�a chu?t c?a tr�nh duy?t.


## Sân trong, phòng tập kết và cầu thang · 15/12/2026

Godot 4.7.2 GL Compatibility, 1280 × 720, cùng góc máy và ánh sáng. Bảo vệ và nhãn gỡ lỗi có thể khác vị trí.

| Góc máy | 26d2e44 | Bản mới |
|---|---|---|
| Áp phích dịch vụ | [Trước](images/architecture-01-before.png) | [Sau](images/architecture-01-after.png) |
| Mép sàn trên vòm | [Trước](images/architecture-02-before.png) | [Sau](images/architecture-02-after.png) |
| Tường và hàng cây | [Trước](images/architecture-03-before.png) | [Sau](images/architecture-03-after.png) |
| Lan can gỗ | [Trước](images/architecture-04-before.png) | [Sau](images/architecture-04-after.png) |
| Gờ đặt T2 và cửa sổ | [Trước](images/architecture-05-before.png) | [Sau](images/architecture-05-after.png) |
| Sàn phòng tập kết | [Trước](images/architecture-06-before.png) | [Sau](images/architecture-06-after.png) |
| Thang A | [Trước](images/architecture-07-before.png) | [Sau](images/architecture-07-after.png) |
| Thang B | [Trước](images/architecture-08-before.png) | [Sau](images/architecture-08-after.png) |
| Cửa từ sảnh | [Trước](images/architecture-09-before.png) | [Sau](images/architecture-09-after.png) |
| Cửa từ Lịch sử | [Trước](images/architecture-10-before.png) | [Sau](images/architecture-10-after.png) |

- Mỗi cạnh sân có 5 nhịp và 38 nan gỗ. Giữ vùng che khi cúi. Áp phích nằm đối diện quầy, bên cạnh cửa dịch vụ.
- Gờ T2 cách cửa sổ 3 m. E giao tranh, Q đặt tạm. Hai cửa thang mở tự do. Dựng lại cửa B rộng 2 m bằng build_geometry.gd -- --refresh-stairs rồi chạy bake_navigation.gd. Phân vùng monotone giữ chiếu nghỉ B khi cửa đóng.
- Kiểm tra dựng lại qua 9 scene. Lối đi và tuần tra qua 118/118 mục, dịch vụ 31/31, vận chuyển T2 83/83.
- Gói Web 181.237.556 byte trước nén HTTP, tăng 782.660 byte (0,75 MiB) so với mốc lịch sử h-web 180.454.896 byte. Kiểm tra trực tiếp PCK bằng Godot headless xác nhận hai chế độ với 9 và 0 bảo vệ, hai cửa, áp phích và gờ T2. Kiểm tra đóng gói đạt 9/9 scene. Chưa thử trực tiếp trên trình duyệt.
- Môi trường 130/130, phối màu 51/51, hồi quy kiến trúc và cửa 36/36. Lượt đầu phát hiện thang B mất đường đi và kiểm tra cũ giả định có trụ đá giữa nhịp. Sau khi bake lại và kiểm tra đúng vị trí nan gỗ, cả hai thang có đường riêng giữa hai tầng.

### Thời gian khung hình

Godot GL Compatibility trên RTX 3050 Laptop, 1280 × 720. Mỗi góc làm nóng 45 khung rồi đo 3 lượt × 120 khung. Bảng ghi trung vị của ba kết quả từng chỉ số theo ms. Runner tích hợp chạy đồng thời nên số đo có nhiễu, đặc biệt tại lan can có một lượt p95 đạt 15,27 ms.

| Góc | Trung vị trước → sau | p95 trước → sau |
|---|---|---|
| Sân | 2,31 → 2,77 | 3,17 → 3,49 |
| Lan can | 3,46 → 3,76 | 7,49 → 4,53 |
| Tập kết | 1,87 → 1,74 | 2,57 → 3,14 |

Đo lại sau khi dừng runner, cùng cấu hình và cách tổng hợp. Thời gian ở lan can dao động mạnh, cần theo dõi trên Web.

| Góc | Trung vị trước → sau (ms) | p95 trước → sau (ms) |
|---|---|---|
| Sân | 3,16 → 2,52 | 5,93 → 3,09 |
| Lan can | 3,37 → 4,22 | 4,13 → 11,78 |
| Tập kết | 1,71 → 1,72 | 2,27 → 2,19 |

Runner tích hợp tests/test_scene.tscn ban đầu báo hai lỗi lưu thiết lập HUD Expanded Library. Bài HUD độc lập và lượt chạy lại toàn bộ với APPDATA trỏ đến .local/architecture-user đều đạt. Godot 4.7.2 --headless --fixed-fps 60 trả mã 0 và in All tests passed. Log ở .local/architecture-final-runner.log.


## Vi?n lan can t?ng 2 v? ??u t??ng s?n trong

- Lan can d?ng v?n g? c?a c?a v?i ba ?? s?ng ri?ng. D?i v?a v? g? ?? n?m v? ph?a s?n, th?p h?n m?t ?i.
- T??ng th?p v? h?ng l? d?ng t?i c?t c?nh l?i v?o. Collider t??ng k?t th?c t?i tr?c c?t, h?ng l? r?ng 28 cm n?m gi?a m?t t??ng r?ng 30 cm.
- Ki?m tra d?ng l?i qua 9 scene. M?i tr??ng 130/130, l?i ?i v? tu?n tra 118/118. B?i h?i quy ki?n tr?c v? c?a tr? m? 0.
- Hai c?p ?nh Godot GL Compatibility ? 1280 ? 720. Lan can [tr??c](images/rail-end-01-before.png) v? [sau](images/rail-end-01-after.png). L?i s?n [tr??c](images/rail-end-02-before.png) v? [sau](images/rail-end-02-after.png).
- T?i g?c lan can, trung v? c?a ba l??t ?o t?ng t? 6,57 l?n 7,12 ms v? p95 t? 11,22 l?n 11,26 ms. ?o l?c c?c b?i ki?m tra headless ch?y ??ng th?i, n?n ??y l? s? tham kh?o.
## Đèn hành lang và lan can tầng 2

So với `11b23de`, ba đèn tường A, B và C giữ nguyên vị trí chao. Nguồn sáng nằm thấp hơn tâm chao 22 cm, nghiêng 22° từ phương thẳng đứng xuống phía lối đi. Mỗi đèn dùng `SpotLight3D` màu `#FFD3A0`, năng lượng 4,5, tầm 5 m và góc 50°. Không bật bóng động. Lớp nhận sáng riêng gồm mặt sàn tầng 2, tường hành lang, vòm và lan can. Nhân vật vẫn nhận ánh sáng chung.

Lan can dùng chung một ảnh màu 512 × 512 lấy vân từ Wood051, dùng lại bản đồ pháp tuyến và độ nhám. Nan gỗ sồi màu mật ong `#C99A68`, tay vịn `#A57245`, đế `#AE7F52`. Giữ nguyên hình học, va chạm và ánh sáng môi trường. Khi dựng lại, bảng kê tự đồng bộ số bàn, đèn bàn, tủ và kệ đã giảm từ đợt dọn phòng tập kết.

### Kiểm tra hình ảnh

[So sánh toàn bộ, trước bên trái và sau bên phải](images/upper-light-comparison.png) · [12 góc dọc lan can](images/upper-light-motion.png)

Chụp bằng Godot 4.7.2 GL Compatibility, 1280 × 720, cố định camera và ánh sáng nền. Mỗi hàng đo cùng hình chữ nhật trên hai ảnh, tọa độ tính từ góc trên trái. Giá trị là trung bình 0,2126 R + 0,7152 G + 0,0722 B trên thang 0–255 của ảnh chụp.

| Vùng đo | x, y · rộng × cao (px) | Trước | Sau |
|---|---|---:|---:|
| Trần trên đèn A | 600, 152 · 45 × 45 | [160,3](images/upper-light-ceiling-before.png) | [72,3](images/upper-light-ceiling-after.png) |
| Sàn hành lang A | 533, 493 · 49 × 36 | [45,7](images/upper-light-A-before.png) | [114,3](images/upper-light-A-after.png) |
| Sàn hành lang B | 690, 493 · 49 × 36 | [40,1](images/upper-light-B-before.png) | [111,6](images/upper-light-B-after.png) |
| Sàn hành lang C | 525, 493 · 49 × 36 | [78,8](images/upper-light-C-before.png) | [147,4](images/upper-light-C-after.png) |
| Tay vịn | 330, 280 · 240 × 25 | [29,0](images/upper-light-oak-before.png) | [60,3](images/upper-light-oak-after.png) |
| Nan | 476, 390 · 9 × 15 | 42,0 | 80,6 |
| Đế | 330, 459 · 240 × 24 | 30,8 | 65,0 |

Ở mỗi phòng tranh, ảnh nhìn về mặt trong tường treo đèn khi bật và tắt cả ba nguồn sáng có cùng SHA-256. Khi kiểm tra dọc lan can qua 12 vị trí cách nhau 0,5 m, không thấy vạch chồng mặt ở viền.

### Kiểm tra tự động

- `prepare_courtyard_palette.gd -- --check` xác nhận đủ 14 vật liệu. `apply_environment_art.gd -- --check` đạt cả 9 scene.
- `verify_environment_art.gd` đạt 150/150, gồm hướng chiếu, vùng nhận sáng và ba sắc độ gỗ. `verify_courtyard_palette.gd` đạt 52/52.
- `tests/test_scene.tscn` chạy với `--headless --fixed-fps 60`, trả mã 0 và báo `All tests passed`. Các lượt headless có cảnh báo về kho chứng chỉ Windows. Công cụ dựng bảng màu đọc trực tiếp ảnh nguồn khi kiểm tra ngoại tuyến.

### Thời gian khung hình

Đo xen kẽ bản gốc và bản mới trên RTX 3050 Laptop, GL Compatibility ở 1280 × 720, tắt VSync, dừng xử lý gameplay. Với mỗi góc, làm nóng 40 khung hình rồi lấy 120 mẫu mỗi lượt. Bảng ghi trung vị của ba lượt cho từng chỉ số, đơn vị ms.

| Góc | Trung vị trước → sau | p95 trước → sau |
|---|---:|---:|
| Hành lang A | 5,45 → 4,14 | 11,23 → 7,83 |
| Hành lang C | 6,29 → 4,59 | 12,28 → 9,32 |
| Lan can | 8,52 → 4,89 | 16,79 → 11,85 |

Lượt đầu dao động lớn, nhất là tại hành lang A với p95 tăng từ 26,14 lên 34,68 ms. Hai lượt tiếp theo đều thấp hơn ở cả ba góc. Chưa thấy mức chậm lặp lại. Các số này chỉ phản ánh ba góc chụp trên máy thử. Log đo và ảnh kiểm tra ánh sáng lọt qua tường nằm ở `.local/venetian-night-v2/upper-light/`.
