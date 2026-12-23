# Đánh giá lần đầu khám phá

Chạy bản có bảo vệ, mỗi lượt dùng một người thử AI mới chỉ nhận ảnh và thao tác bàn phím, chuột. Cho phép dùng trợ giúp trong game. Không đọc mã, dữ liệu đo, lời giải hay kết quả lượt khác. Không thay đổi trạng thái nhân vật bằng công cụ. Ghi riêng lỗi công cụ và chạy bù bằng phiên mới.

Kết thúc ở WIN, FAILED hoặc 1.200 giây chơi. Tiếp tục sau khi bị bắt. Ghi thời gian hoạt động, số lần bị bắt và truy đuổi, tiến độ, vị trí khó đi và thao tác khó hiểu. Tách thời gian chờ phân tích ảnh. Ghi nhận hợp đồng hoặc biến thể két sắt sau lượt.

Chạy ba lượt mỗi map. Thêm hai lượt khi có cả thắng lẫn thua, thời gian thắng lệch trên 300 giây hoặc số lần bị bắt lệch ít nhất ba. Tính điểm trung bình trước khi làm tròn. Lượt thắng tính tối đa 15 điểm thời gian, lượt chưa thắng tính 75 điểm. Cộng tối đa 25 điểm cho ba lần bị bắt. Các mốc đổi mức là 10, 25, 50, 75.

Chạy score.ps1 với đường dẫn CSV chứa map, trial, result, seconds, catches. Chỉ đưa lượt hợp lệ vào bảng. Mức 0 là chưa đủ dữ liệu. Kết quả mô phỏng theo ảnh cần đối chiếu thêm với người chơi thực tế.
