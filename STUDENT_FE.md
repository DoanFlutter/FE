# Flutter sinh viên

- Danh sách, chi tiết và trạng thái đăng ký lấy từ API hiện có.
- Đăng ký và hủy dùng POST /api/registers và POST /api/registers/cancel, body {activityId: id}. Đây là giả định chưa được đối chiếu với mã nguồn BE. Sửa tập trung trong ActivityService nếu router khác.
- Hoạt động đã đăng ký lọc is_registered từ API GET /activities; cần kiểm tra BE trả đầy đủ hoạt động của sinh viên.
- Thông báo đăng ký/hủy lưu trên thiết bị theo mã sinh viên, chỉ ghi khi API thành công. Không phải thông báo hệ thống từ máy chủ.
- Chưa chạy flutter analyze hoặc kiểm thử tích hợp với BE. Không thay đổi BE/admin.
