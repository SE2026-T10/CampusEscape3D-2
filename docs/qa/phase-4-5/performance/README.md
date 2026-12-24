# Hiệu năng theo tuyến · 555a882

Đo trên máy kiểm thử ngày 24/12/2026. Windows dùng NVIDIA GeForce RTX 3050 6GB Laptop GPU, Chrome dùng ANGLE Intel Graphics D3D11. Chênh lệch giữa hai cột còn phụ thuộc GPU và trình duyệt.

Dùng bản xuất QA riêng, 1280 × 720, Compatibility, không đặt giới hạn FPS trong game. Mỗi lượt chạy một tiến trình mới, làm nóng 15 giây, sau đó đo theo khung hình `frame_post_draw` trên toàn tuyến. Camera di chuyển theo navmesh, nhân vật ở điểm xuất phát. Bản đo mở lối qua cửa ISG và cửa bắt đầu Museum Heist. Đây là phép đo render, không xác nhận thao tác hoặc thắng nhiệm vụ.

Để dựng lại phép đo, dùng [tọa độ các mốc](routes.csv) theo thứ tự trong từng map, hạt giống ngẫu nhiên 2 và đường đi ngắn trên navmesh giữa từng cặp mốc. Đặt camera cao 1,55 m, tốc độ 4 m/s, nhìn ngang theo hướng di chuyển. Loại lượt thiếu tuyến, lệch mốc quá 2,5 m, bị tạm dừng ngoài chuyển cảnh hoặc mất camera. Bỏ qua đoạn ngắn hơn 5 cm.

Mỗi dòng lấy trung vị của ba lượt. FPS TB tính bằng số khung hình chia cho tổng thời gian mẫu. FPS giữa quy đổi từ thời gian khung hình trung vị. Ngưỡng nghiệm thu dùng p95 ≤ 16,67 ms trên Windows và ≤ 33,33 ms trên Web. Đối chiếu [dữ liệu từng lượt](runs.csv).

| Nền tảng | Nhiệm vụ | Chất lượng | FPS TB | FPS giữa | p95 ms | p99 ms | Đạt |
|---|---|---|---:|---:|---:|---:|---|
| Windows | Expanded Library | Cao | 247,17 | 287,69 | 7,83 | 10,46 | Có |
| Windows | K17 | Cao | 124,39 | 133,35 | 14,19 | 17,21 | Có |
| Windows | ISG Museum | Cao | 246,91 | 274,35 | 6,13 | 7,58 | Có |
| Windows | Museum Heist | Cao | 359,30 | 438,79 | 4,05 | 6,87 | Có |
| Windows | Morning Grocery | Cao | 279,25 | 290,87 | 4,90 | 5,72 | Có |
| Web | Expanded Library | Cao | 56,56 | 68,07 | 30,50 | 38,14 | Có |
| Web | K17 | Cao | 24,67 | 31,25 | 69,08 | 81,86 | Không |
| Web | K17 | Trung bình | 18,88 | 22,71 | 79,08 | 95,53 | Không |
| Web | K17 | Thấp | 19,27 | 23,04 | 77,38 | 91,45 | Không |
| Web | ISG Museum | Cao | 14,14 | 30,12 | 84,15 | 111,52 | Không |
| Web | ISG Museum | Trung bình | 11,65 | 24,34 | 88,67 | 125,00 | Không |
| Web | ISG Museum | Thấp | 13,02 | 26,95 | 80,38 | 106,68 | Không |
| Web | Museum Heist | Cao | 26,45 | 66,36 | 47,69 | 68,21 | Không |
| Web | Museum Heist | Trung bình | 14,39 | 30,42 | 69,28 | 143,95 | Không |
| Web | Museum Heist | Thấp | 14,59 | 29,43 | 68,71 | 165,26 | Không |
| Web | Morning Grocery | Cao | 36,26 | 37,49 | 35,99 | 40,38 | Không |
| Web | Morning Grocery | Trung bình | 21,61 | 21,79 | 61,96 | 68,25 | Không |
| Web | Morning Grocery | Thấp | 22,04 | 22,82 | 62,05 | 69,36 | Không |

## Diễn giải

- Hai lượt K17 đầu bị ngắt giữa chặng 5 và đã bị loại. Khi nhân vật đứng lại bị bắt, hiệu ứng hồi sinh tạm dừng scene. Công cụ đo chờ hết hiệu ứng, kiểm tra camera còn hoạt động, rồi tiếp tục đúng chặng. Cột `excluded_ms` ghi thời gian chờ, `fades` ghi số lần gián đoạn mỗi lượt.
- Thang render 3D lần lượt là 100%, 85% và 70%. Chỉ đề xuất một mức khi p95 của mức đó đạt ngưỡng. Dữ liệu trên máy này không cho thấy giảm độ phân giải luôn làm p95 tốt hơn. Cần kiểm tra thêm CPU, chi phí trình duyệt và nhiệt độ trước khi kết luận nguyên nhân.
- `load_ms` chỉ đo thời gian thay scene. `video_mem` là số byte cao nhất đọc từ bộ đếm của engine. Bộ đếm RAM tĩnh trả 0 trong bản release nên đã bỏ khỏi bảng. Draw calls và primitives là trung vị lấy mẫu mỗi 15 khung hình.

**Windows** · Expanded Library (Cao), K17 (Cao), ISG Museum (Cao), Museum Heist (Cao), Morning Grocery (Cao).

**Web** · Expanded Library (Cao), K17 (chưa đạt), ISG Museum (chưa đạt), Museum Heist (chưa đạt), Morning Grocery (chưa đạt).
