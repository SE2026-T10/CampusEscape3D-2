# Lỗi đang mở

## QA45-01 · P0 · Map Flow còn cảnh báo khi thoát

Chạy Godot 4.7.2 headless với tools/map_flow.gd. Kết thúc ba chu kỳ mong đợi log sạch. Lượt verbose ghi 28 RefCounted, reference count 0. Chạy lại ngoài sandbox vẫn báo 27 ObjectDB. Menu giữ 279 node, 0 orphan, 2 con trực tiếp của root từ chu kỳ 1 đến 3. Chưa xác định nguồn và chưa chứng minh bộ nhớ tăng tích lũy. CI sẽ chặn. Log map.log và map2.log lưu cục bộ.

## QA45-02 · Đã kiểm tra lại · HUD QA

Lượt đầu ghi 12 lỗi trên Expanded Library. Bổ sung khôi phục khi fixture bị pause lúc mở cửa sổ. Chạy lại đạt 1.964 kiểm tra. Thay đổi chỉ áp dụng trong công cụ kiểm thử, không thay đổi pause khi chơi.
