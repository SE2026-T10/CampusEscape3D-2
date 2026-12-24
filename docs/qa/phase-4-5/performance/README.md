# Hiệu năng theo tuyến

Xem [kết quả sau khi điều chỉnh bóng đổ](#đo-lại-bóng-đổ-trên-web) cho bốn nhiệm vụ Web.

## Mốc đối chứng `555a882`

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

## Đo lại bóng đổ trên Web

Bản QA có cùng tuyến, hạt giống, độ phân giải và GPU với mốc trên. Chạy riêng từng phiên Chrome, ba lần ở mức Cao cho bốn map. Khi trung vị p95 vượt 33,33 ms, đo thêm ba lần cho mỗi mức còn lại. Mỗi dòng dưới đây là trung vị ba lần, tính riêng từng chỉ số. Để đánh giá gần 60 FPS trên Windows và 30 FPS trên Web, cho phép lệch 5% theo thời gian khung hình. Trung vị p95 tối đa 17,5 ms trên Windows (khoảng 57,1 FPS) và 35 ms trên Web (khoảng 28,6 FPS). Giữ số đo gốc và ghi riêng các trường hợp chỉ đạt trong sai số. Cột phần trăm âm nghĩa là thời gian khung hình giảm. Xem [30 lượt thử](web-shadow-runs.csv).

| Map | Mức | p95 cũ (ms) | p95 thử (ms) | Thay đổi | FPS TB | p99 thử (ms) | Lệnh vẽ cũ → thử | Phân loại |
|---|---|---:|---:|---:|---:|---:|---:|---|
| K17 | Cao | 69,08 | 44,73 | -35,2% | 39,41 | 68,43 | 778 → 592 | Chưa |
| K17 | Trung bình | 79,08 | 38,59 | -51,2% | 35,86 | 46,73 | 919 → 648 | Chưa |
| K17 | Thấp | 77,38 | 34,51 | -55,4% | 37,19 | 44,43 | 912 → 577 | Trong sai số |
| ISG Museum | Cao | 84,15 | 92,98 | +10,5% | 9,19 | 122,66 | 709 → 526 | Chưa |
| ISG Museum | Trung bình | 88,67 | 58,53 | -34,0% | 17,36 | 73,03 | 769 → 562 | Chưa |
| ISG Museum | Thấp | 80,38 | 65,97 | -17,9% | 14,73 | 76,00 | 752 → 566 | Chưa |
| Museum Heist | Cao | 47,69 | 36,02 | -24,5% | 38,34 | 45,10 | 357 → 253 | Chưa |
| Museum Heist | Trung bình | 69,28 | 33,34 | -51,9% | 35,95 | 42,59 | 454 → 329 | Trong sai số |
| Museum Heist | Thấp | 68,71 | 40,38 | -41,2% | 29,12 | 44,68 | 463 → 319 | Chưa |
| Morning Grocery | Cao | 35,99 | 21,18 | -41,2% | 65,51 | 32,45 | 805 → 670 | Đạt |

Ba cấu hình đạt ở K17 (Thấp), Museum Heist (Trung bình) và Morning Grocery (Cao) vẫn có một lượt vượt 35 ms trong ba lần đo, lần lượt là 56,73 ms, 43,73 ms và 35,98 ms. Cần thử thêm trên các GPU khác trước khi kết luận game giữ ổn định 30 FPS. Morning Grocery đã đạt ở mức Cao nên chưa đo lại hai mức còn lại.

### Đối chứng khi chậm hơn

Đo lại luân phiên bản gốc và bản thử, đổi thứ tự trong cặp thứ hai. Giữ cả lượt chậm trong [dữ liệu đối chứng](web-shadow-retest.csv). Không dùng FPS trung bình để thay tiêu chí p95.

| Map | Mức | p95 gốc (ms) | p95 thử (ms) | Thay đổi |
|---|---|---:|---:|---:|
| ISG Museum | Cao | 90,75 | 75,33 | -16,99 % |

Ở ISG mức Cao, trung vị p95 ban đầu tăng 10,5% với một lượt 226,89 ms. Đo lại xen kẽ cho trung vị 90,76 → 75,34 ms, hai cặp nhanh hơn và một cặp chậm hơn 0,35 ms. Giữ thay đổi. Trên Intel, ISG chạy tốt nhất ở Trung bình (58,53 ms) nhưng chưa đạt 35 ms.

### Cấu hình giữ trong `99b6625`

| Map | Mức áp dụng giới hạn mới | Mức cao nhất đạt |
|---|---|---|
| K17 | Cao, Trung bình, Thấp | Thấp |
| ISG Museum | Cao, Trung bình, Thấp | Chưa đạt |
| Museum Heist | Cao, Trung bình, Thấp | Trung bình |
| Morning Grocery | Cao, Trung bình, Thấp | Cao |

Ở các mức giữ thay đổi, Web vẽ bóng của nguồn sáng chính trong một lượt với giới hạn 45, 32 hoặc 24 m. Bóng đèn rọi ở K17 và Museum Heist mờ dần từ 23, 16 hoặc 10 m. Giữ cường độ và phạm vi chiếu sáng. Đánh đổi là bóng xa có thể mờ sớm hơn. Windows và Expanded Library giữ nguyên. K17 vốn giới hạn bóng ở sân theo vị trí nhân vật. Camera thử di chuyển độc lập trong khi nhân vật đứng tại điểm xuất phát, nên mức cải thiện trên tuyến không đại diện riêng cho lúc chạy qua sân.

Gói QA có camera đo riêng và dùng cùng tham số bóng với bản xuất cuối. Bản phát hành cục bộ áp dụng các cấu hình được giữ và xử lý đổi chất lượng khi tạm dừng cảnh rút lui K17. Các lượt đo không đi qua cảnh kết thúc này. Chưa đánh giá bằng mắt toàn bộ thay đổi bóng ở từng góc chơi.
