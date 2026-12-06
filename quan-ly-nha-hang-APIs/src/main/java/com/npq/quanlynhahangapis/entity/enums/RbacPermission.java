package com.npq.quanlynhahangapis.entity.enums;

import lombok.Getter;

@Getter
public enum RbacPermission {
    DASHBOARD_VIEW("Tổng quan", "Xem bảng điều khiển & thống kê", "Xem KPI, biểu đồ doanh thu, top món và tình hình vận hành"),
    REPORT_EXPORT("Tổng quan", "Xuất báo cáo CSV", "Tải xuống dữ liệu thống kê và doanh thu dạng CSV"),
    BRANCH_VIEW("Chi nhánh", "Xem danh sách chi nhánh", "Xem thông tin hoạt động các chi nhánh"),
    BRANCH_MANAGE("Chi nhánh", "Quản lý chi nhánh", "Thêm, sửa, khóa/mở hoạt động chi nhánh"),
    TABLE_VIEW("Bàn", "Xem sơ đồ bàn", "Theo dõi trạng thái bàn trống và bàn đang phục vụ"),
    TABLE_MANAGE("Bàn", "Quản lý bàn", "Tạo bàn mới và cập nhật trạng thái bàn"),
    MENU_VIEW("Thực đơn", "Xem thực đơn", "Xem danh sách món ăn, thức uống và dịch vụ"),
    MENU_MANAGE("Thực đơn", "Quản lý thực đơn", "Thêm, cập nhật và điều chỉnh trạng thái món"),
    BOOKING_VIEW_OWN("Đặt lịch", "Xem lịch đặt cá nhân", "Theo dõi và tự hủy lịch đặt của chính mình"),
    BOOKING_CREATE("Đặt lịch", "Tạo lịch đặt bàn", "Đặt bàn trực tuyến và chọn món trước"),
    BOOKING_VIEW_ALL("Đặt lịch", "Xem toàn bộ lịch đặt", "Theo dõi tất cả lịch đặt bàn của khách hàng"),
    BOOKING_MANAGE("Đặt lịch", "Xử lý đặt lịch", "Xác nhận, xếp bàn, check-in và hủy lịch đặt"),
    INVOICE_VIEW("Hóa đơn & POS", "Xem hóa đơn", "Xem danh sách và chi tiết hóa đơn tại quầy"),
    INVOICE_MANAGE("Hóa đơn & POS", "Lập & thanh toán hóa đơn", "Tạo hóa đơn POS, gọi thêm món và thanh toán"),
    INVOICE_DELETE("Hóa đơn & POS", "Xóa hóa đơn", "Xóa bỏ hóa đơn khỏi hệ thống"),
    USER_VIEW("Người dùng", "Xem danh sách tài khoản", "Tra cứu tài khoản nhân sự và khách hàng"),
    USER_MANAGE("Người dùng", "Quản lý tài khoản", "Tạo tài khoản quản lý, khóa/mở khóa tài khoản"),
    RBAC_MANAGE("Bảo mật & RBAC", "Phân quyền & phiên JWT", "Gán vai trò RBAC, kiểm tra ma trận quyền và thu hồi phiên"),
    SETTINGS_MANAGE("Hệ thống", "Cài đặt hệ thống", "Cấu hình thông số hiển thị và tùy chọn vận hành");

    private final String module;
    private final String label;
    private final String description;

    RbacPermission(String module, String label, String description) {
        this.module = module;
        this.label = label;
        this.description = description;
    }
}
