LKTK Asset Editor — nguyên mẫu Godot 4
Mở project.godot bằng Godot 4. Chạy F6/F5 (F5 dùng main scene).
Chọn tài nguyên, kéo/thêm/xóa điểm, tạo vùng chữ nhật nếu chưa có polygon.
Kiểm thử: dùng nút 8 hướng hoặc phím mũi tên. Lưu JSON: lưu nội bộ user:// và chọn đường dẫn xuất.
Chỉ chỉnh polygon đầu tiên của mỗi vật thể; các polygon phụ được giữ nguyên khi chỉnh polygon đầu tiên. Bỏ va chạm xóa tất cả polygon của vật thể.
Chưa kiểm thử Godot hoặc Android, chưa có APK. FileDialog có thể không ghi được Download trên Android do scoped storage.

V0.2: Nhập PNG, cắt lưới, nhiều polygon, vẽ nền 32px, đặt/xóa vật thể, dịch vùng nhìn, hoạt ảnh tùy chọn, chơi thử physics, lưu một dự án và xuất ZIP. ZIP có bảng ánh xạ đường dẫn file_mapping. Chưa có cắt vùng tự do, tách nền, nhiều dự án, chunk streaming, joystick analog, chỉnh điểm neo, nhập lại ZIP hay tự lưu. FileDialog Android cần kiểm tra trên máy thật. Chưa chạy Godot/build APK. Khi export APK nhớ include *.json.
