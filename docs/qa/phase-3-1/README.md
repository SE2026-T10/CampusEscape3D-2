# Giai đoạn 3.1 — HUD vật phẩm

Các ảnh được chụp trong Godot 4.7.2 ở 1280 × 720. Kịch bản chụp cấp vật phẩm cho từng map để ghi lại cùng góc nhìn ở ba trạng thái.

| Map | Túi trống | Có vật phẩm | Đổi ô |
| --- | --- | --- | --- |
| Expanded Library | [Ảnh](images/expanded_library-empty.png) | [Ảnh](images/expanded_library-items.png) | [Ảnh](images/expanded_library-selected.png) |
| K17 | [Ảnh](images/intelligence_k17-empty.png) | [Ảnh](images/intelligence_k17-items.png) | [Ảnh](images/intelligence_k17-selected.png) |
| Morning Grocery | [Ảnh](images/grocery_morning-empty.png) | [Ảnh](images/grocery_morning-items.png) | [Ảnh](images/grocery_morning-selected.png) |
| ISG Museum | [Ảnh](images/isg_museum-empty.png) | [Ảnh](images/isg_museum-items.png) | [Ảnh](images/isg_museum-selected.png) |

## Kiểm thử

- HUD QA đạt 590 kiểm tra, bao gồm kiểm tra bố cục ở 1024 × 576, 1280 × 720 và 1920 × 1080 với các tỷ lệ HUD của game.
- ISG Demo đạt 83 kiểm tra, Carry đạt 86 và chế độ chỉnh bản đồ đạt 82.
- ISG Contract đạt 134 kiểm tra. Bài thử nhặt chìa khóa và dây theo hai thứ tự, mở khóa phòng B, buộc dây rồi bị bắt ba lần trong cùng lượt. Mỗi lần cửa khóa lại, cửa sổ không còn dây và cả hai vật phẩm xuất hiện lại để nhặt và sử dụng.
- Godot kiểm tra biên dịch 425 script thành công. Các lượt headless có cảnh báo đọc kho chứng chỉ Windows.
- Map Flow đạt 282 kiểm tra qua 48 lượt tải scene. Bộ kiểm tra Morning Grocery chạy riêng và không có lỗi.
