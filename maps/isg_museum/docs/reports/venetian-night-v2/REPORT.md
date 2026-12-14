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
