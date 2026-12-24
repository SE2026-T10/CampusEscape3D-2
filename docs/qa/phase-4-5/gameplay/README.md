# Tương tác trên bản phát hành · 555a882

Ngày 24/12/2026, mở từng nhiệm vụ chính từ menu với bảo vệ hoạt động. Windows gửi phím và chuột khi đúng cửa sổ và tiến trình game có focus, dừng nếu mất focus. Web gửi sự kiện vào trang game trong Chrome, đã xác nhận khóa chuột ở cả năm map. Các lượt dưới đây không gọi API gameplay, không dịch chuyển nhân vật và không thay đổi tiến độ từ bên ngoài.

| Nhiệm vụ | Windows | Web |
|---|---|---|
| Expanded Library | [Mở nhật ký bằng J và đọc hai manh mối](library-win.png) | [Mở nhiệm vụ bằng K sau khi vào thư viện, 1/8](library-web.png) |
| K17 | [Cải trang và lấy giấy thông hành, 3/8](k17-pass.png) | [Dừng trước hàng rào, còn mặc thường phục, 0/8](k17-web.png) |
| ISG Museum | [Sau hội thoại, V hiện vé 7643 chưa xác thực](isg-win.png) | [K hiện hợp đồng ba hiện vật, gồm tranh T3](isg-web.png) |
| Museum Heist | [Thắng qua cửa chính, 01:38, bị bắt 0 lần, 5/5](museum-win-result.png) | [Thắng qua cửa chính, 01:47, bị bắt 0 lần, 5/5](museum-web-result.png) |
| Morning Grocery | [Vào cửa hàng, ba món chưa lấy](grocery-win.png) | [Đến dãy hàng, hiển thị chỉ dẫn và danh sách](grocery-web.png) |

**Đã xác nhận 5/10 lượt thắng.** Bảng trên ghi các mốc lần đầu. Chưa thử rút lui qua sân K17 để so sánh ba cách dùng thể lực. Chưa xác nhận đủ bốn hợp đồng ISG và mọi đường thoát của thư viện, cửa hàng.

## Chơi lại tám trường hợp còn thiếu

Vẫn dùng hai gói `555a882` để giữ nguyên điều kiện của lượt đầu. Trên Windows, công cụ chỉ gửi phím và chuột khi cửa sổ đang hoạt động thuộc đúng tiến trình vừa mở. Các lần không lấy được focus đã dừng trước khi gửi phím. Trên Web, thao tác qua Chrome, đọc thông tin trên màn hình và nhấp lại để khóa chuột khi game yêu cầu.

| Map | Windows | Web |
|---|---|---|
| Expanded Library | [Lên thang S1](library-stairs-win.png), [bị bắt ở khu đọc sách](library-reading-win.png) trước điểm lưu Văn phòng | [Mở G2](library-gate-web.png) ở 5/8. Có hai thẻ và bộ dụng cụ, điện kho đã bật, camera đã tắt |
| K17 | [Cải trang và gặp cảnh báo](k17-alert-win.png) trong phòng trực. Lượt trước đã lấy được giấy | [Lấy giấy thông hành và chai](k17-bottle-web.png) ở 3/8. Sau khi bị bắt trước điểm lưu, [trở về 0/8](k17-reset-web.png) |
| ISG Museum | [Xác thực thành công](isg-verified-win.png), sau đó [trở về lối vào, giữ hợp đồng](isg-reset-win.png) | [Vé 1235](isg-initial-web.png) cho sự kiện *Kiệt tác trở về*. Sau khi đã xác thực và bị bắt, [vé giữ nguyên số và mất quyền lên tầng 2](isg-reset-web.png). [Xác thực lại thành công](isg-verified-web.png) |
| Morning Grocery | [Đã lấy đủ ba món](grocery-list-win.png). Công cụ bỏ sót dấu tích cuối khi bảng dài ra và dừng trước lối thoát | [Lấy được hai món](grocery-list-web.png). Một [lượt khác bị bắt](grocery-caught-web.png) trước khi thoát |

Bảng trên ghi tiến độ các lượt chưa thoát. Các lượt thắng tiếp theo có ảnh kết quả bên dưới. Ở ISG, việc trả lời bốn câu dùng chữ và số hiển thị trên ảnh vé chụp trước khi nói chuyện. Trên Web, một đợt thử trước đã đọc 26 danh sách và đi ba tuyến ngắn không có két. Số danh sách đã xem không đại diện cho số lượt chơi trọn vẹn.

**Morning Grocery trên Windows · 00:49** Sau khi sửa công cụ đọc bảng, chơi lại từ menu, lấy [whisky, trứng cá muối và sữa bột](grocery-three-win.png). Chạy qua [cửa kho ở tường phía bắc](grocery-exit-win.png) khi bị truy đuổi. Không dùng két ở lượt này. [Màn thắng, 4/4 mục tiêu, 0 lần bị bắt](grocery-win-result.png).

**Morning Grocery trên Web · 00:35** Trong lượt mới từ menu, lấy [đủ ba món](grocery-all-web.png) rồi chạy qua [cửa sau phía đông](grocery-exit-web.png). Trình duyệt nhả chuột ở màn kết quả. Lượt này cũng không cần mở két. [Màn thắng, 4/4 mục tiêu, 0 lần bị bắt](grocery-web-result.png).

**K17 trên Web · 04:54** Sau khi qua B1, dùng hai chai làm nghi binh và giữ E để [lấy Mật lệnh 04](k17-orders-web.png). Rút qua [cổng bảo trì phía đông](k17-maintenance-web.png). Chrome nhả khóa chuột khi hiện kết quả. Công cụ dừng vì không thể tiếp tục điều khiển, ảnh xác nhận đã hoàn thành trước khi dừng. [Màn thắng, 8/8 mục tiêu, 0 lần bị bắt](k17-web-result.png).

**Museum Heist trên Windows** · Qua sảnh, đi khom theo hành lang phía bắc, đợi lính đi qua trước khi rẽ vào khu hạn chế. Lấy thẻ bằng E, quay lại theo lối cũ, đi qua [vùng thoát phía tây nam](museum-win-exit.png), chạy ra cửa chính rồi nhấn E từ bên ngoài.

Một lượt khác trên Windows, sau khi [lấy thẻ](museum-win.png), nhân vật [vào chỗ nấp](museum-hiding.png) khi đang bị truy đuổi rồi [bị bắt](museum-caught.png). Đúng với điều kiện trong `HidingSpot.conceals_from()` yêu cầu vào chỗ nấp khi chưa bị nhìn thấy hay truy đuổi. Không kết luận lỗi độ khó từ một lần chơi.

**Museum Heist trên Web** · [Vào sảnh](museum-web.png), đi qua hành lang phía bắc, chỉnh hướng nhìn theo vị trí thẻ trong ảnh chụp. [Lấy thẻ](museum-web-card.png) bằng E, đi khom về gần lối ra rồi chạy qua cửa chính. Chrome ghi nhận khóa chuột, không ghi lỗi JavaScript trong lượt thắng.

**K17 trên Windows** · Lượt đầu [bị bắt khi tiếp cận](k17-win.png). Lượt sau [mặc đồng phục và mang lính](k17-disguise.png), sau đó lấy giấy thông hành vào ô 1. Ở lượt mới, đã [đến điểm lưu B1 ở bước 6/8](k17-b1-win.png). Công cụ nhả E quá sớm nên không lấy được Mật lệnh 04. Sau khi chỉnh thời gian giữ phím, chưa xác nhận được lượt thắng trên Windows vì cửa sổ game mất tiêu điểm.

**ISG trên Windows** · [V không mở vé giữa bài xác thực](isg-quiz-ticket.png). [Sai ba lần](isg-rejected.png) bị khóa 30 giây, [thời gian giảm xuống 29 giây](isg-lockout.png). Đọc bảng tại quầy bằng E rồi dùng [M mở lại bản đồ](isg-map.png). Phát hiện [hội thoại che phụ đề](../BUGS.md#qa45-05).

**Morning Grocery trên Web** · Sau khi nhặt chai whisky, [danh sách đánh dấu món đầu và báo nhân viên cùng camera theo dõi](grocery-start-watch.png). [Ảnh tiếp theo sau khi di chuyển](grocery-reset.png) cho thấy cùng danh sách về 0/3 và hết cảnh báo. Chưa chụp được thời điểm bị bắt để đối chiếu bộ đếm. Đã dùng [Chơi lại từ đầu](grocery-restart.png) để kiểm tra các lượt có danh sách khác nhau.

Một lượt Web khác đã [đánh dấu đủ ba món](grocery-three.png) và chuyển sang mục tiêu tìm lối thoát. Sau khi đi về phía đông, [nhân vật trở lại bên ngoài với danh sách trống](grocery-return.png). Lượt này chưa có màn thắng. Công cụ nhận diện các dấu chấm than trong ảnh để chọn hướng đi, dùng phím E khi đến gần. Mỗi lần đổi danh sách đều qua nút xác nhận chơi lại.

Ở lượt lấy sữa bột, hũ trứng cá muối và hộp nhụy hoa nghệ tây, nhân vật [bị truy đuổi gần dãy tủ đông](grocery-chase.png) dù đã lấy đủ hàng. Sau đó xuất hiện [màn báo bị bắt và hồi sinh](grocery-caught.png). Không tính những lượt chỉ hoàn thành bước lấy đủ ba món là thắng.

**Giới hạn thao tác Windows** · Một số lượt thử trên Grocery không có focus tại cửa sổ game nên không gửi phím. Một lượt kiểm tra HUD cục bộ ở ISG cũng dừng khi cửa sổ mất focus. Không dùng các lượt gián đoạn để kết luận lỗi gameplay.

## Phạm vi kiểm tra tự động

- Bộ tích hợp đi ba tuyến Expanded Library, kiểm tra hai lối ra Morning Grocery với cả hai trạng thái két. K17 đạt 133 kiểm tra nhiệm vụ, 57 an ninh, 36 chế độ thử nghiệm, 44 mở rộng và 129 kiểm tra V4.
- ISG có 11 bài `maps/isg_museum/tools/verify_*.gd` đạt 654 kiểm tra. Các bài gồm hợp đồng và biến thể, quầy dịch vụ, khung trống, mang tranh, đi cầu thang, hiện vật, kho, phòng nhân viên, truy đuổi ở sân và chế độ chỉnh map. Xem [số kiểm tra từng bài](../VALIDATION.json).
- Bốn hợp đồng ISG xuất hiện lần lượt 2.412, 2.567, 2.552 và 2.469 lần trong 10.000 lượt bốc thử. Bài hợp đồng kiểm tra giữ vé và hợp đồng sau khi bị bắt, khóa lại phòng B, lấy lại chìa khóa và dây, giao T2 mới được tính. Bài kho được chạy lại ba lần sau khi sửa bước dọn dẹp.
- Các bài tự động có thể thiết lập tình huống trực tiếp. Chỉ ghi thắng trong [bảng nghiệm thu](../CHECKLIST.md) khi đi hết tuyến bằng phím và chuột trên bản phát hành.
