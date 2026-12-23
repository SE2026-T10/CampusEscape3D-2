# Giai đoạn 4.4 — Thử giảm dung lượng texture

Đã giới hạn độ phân giải import ở 1024 cho bản đồ màu, normal và roughness hoặc ARM của bàn làm việc, đèn trần, hộp điện, kệ trưng bày và phần chậu cây trong Museum Heist. Giữ ảnh nguồn, mipmap và cấu hình kênh hiện có.

| PCK | Windows | Web |
|---|---:|---:|
| Bản xuất trước thay đổi | 266.773.536 byte | 266.773.536 byte |
| Bản thử | 224.840.496 byte | 224.840.496 byte |

Bản thử đạt 214,42 MiB. Chênh lệch thô là khoảng 39,99 MiB mỗi gói. Lượt xuất đối chứng trong sandbox có project.binary rỗng. Bản thử được xuất lại ngoài sandbox và vượt qua kiểm tra 9 scene trên cả Web và Windows. Cần tái xuất bản đối chứng hợp lệ với cùng quyền để chốt mức giảm chính thức.

Bản thử còn chờ ảnh so sánh và kiểm thử tương tác. Chưa xác nhận ngưỡng 210 MiB hoặc mục tiêu FPS. Phần hợp nhất tài nguyên, benchmark có render, tối ưu từng map, chất lượng đồ họa và chu kỳ bộ nhớ vẫn còn trong kế hoạch.

## Hợp nhất animation bảo vệ

Hai thư viện animation có cùng SHA-256. Scene bảo vệ Museum Heist nay tham chiếu bản do builder ISG tạo và đã được khai báo trong manifest. Đã bỏ bản sao Museum Heist. Hai bản xuất sau thay đổi đều có PCK 224.180.548 byte (213,80 MiB), giảm thêm 659.948 byte so với bản thử 1K. Các texture đường ống K17 còn tham chiếu từ mô hình GLB nên được giữ trong bản này.
