package com.npq.quanlynhahangapis.exception;

import lombok.Getter;

@Getter
public enum ErrorCode {
    USER_EXISTED(400, "Tài khoản này đã được sử dụng!"),
    EMAIL_EXISTED(400, "Email này đã được sử dụng!"),
    PHONE_EXISTED(400, "Số điện thọại này đã được sử dụng!"),

    SOURCE_NOT_FOUND(404, "Không tìm thấy "),
    USER_NOT_FOUND(404, "Không tìm thấy người dùng!"),
    ROLE_NOT_FOUND(404, "Người dùng hiện tại chưa được cấp vai trò!"),

    INVALID_CREDENTIALS(400, "Tài khoản hoặc mật khẩu không chính xác!"),
    UNAUTHORIZED(401, "Bạn chưa đăng nhập, vui lòng đăng nhập để sử dụng các tính năng!"),
    TOKEN_EXPIRATION(401, "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại!"),
    INVALID_TOKEN(401, "Token không hợp lệ!"),
    REFRESH_TOKEN_INVALID(401, "Refresh token không hợp lệ, đã hết hạn hoặc đã bị thu hồi!"),
    FORBIDDEN(403, "Bạn không có quyền thực hiện thao tác này!"),
    ACCOUNT_LOCKED(403, "Tài khoản của bạn đã bị khóa! Vui lòng liên hệ quản trị viên."),
    CANNOT_MODIFY_SELF(400, "Không thể tự thay đổi vai trò hoặc khóa chính tài khoản của bạn!"),
    LAST_ADMIN_REQUIRED(400, "Hệ thống phải giữ lại ít nhất một tài khoản ADMIN đang hoạt động!"),
    INTERNAL_SERVER_ERROR(500, "Đã xảy ra lỗi hệ thống, vui lòng thử lại sau!"),

    BRANCH_NOT_FOUND(404, "Không tìm thấy chi nhánh"),
    CLOSED_DAY(400, "Chi nhánh không hoạt động vào ngày này"),
    CAPACITY_EXCEEDED(400, "Chi nhánh không đủ chỗ cho khung giờ này"),
    INVALID_BOOKING_TIME(400, "Thời gian đặt lịch hoặc kết thúc vượt quá giờ hoạt động"),
    FILE_MUST_BE_IMAGE(400, "File tải lên phải là hình ảnh"),
    FAIL_TO_UPLOAD(400, "Tải ảnh lên thất bại"),
    INVALID_TABLE(400, "Bàn đang đang được phục vụ"),
    KHONG_THE_HUY_DAT_LICH(400, "Không thể hủy vì đã cận giờ đặt (dưới 2 tiếng). Vui lòng gọi trực tiếp nhà hàng để được hỗ trợ."),
    DAT_LICH_NOT_OWNER(403, "Bạn không thể hủy đặt lịch này vì bạn không phải là người đặt!");

    private final int status;
    private final String message;

    ErrorCode(int status, String message) {
        this.status = status;
        this.message = message;
    }
}
