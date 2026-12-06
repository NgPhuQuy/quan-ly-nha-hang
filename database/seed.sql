-- =============================================================================
-- Seed data nền cho hệ thống Quản Lý Nhà Hàng (L'DÉLICE)
-- Mật khẩu mặc định cho tất cả tài khoản seed: 12345678
-- Script hỗ trợ chạy lại nhiều lần (idempotent) bằng INSERT IGNORE.
-- =============================================================================

SET NAMES utf8mb4;

-- 1. Người dùng (giữ nguyên dữ liệu hiện có nếu trùng tai_khoan/email/so_dien_thoai)
INSERT IGNORE INTO nguoi_dung (
    tai_khoan,
    mat_khau,
    ho,
    ten,
    email,
    so_dien_thoai,
    vai_tro,
    trang_thai,
    ngay_tao,
    ngay_cap_nhat
) VALUES
    ('admin',   '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Quản Trị', 'Hệ Thống',  'admin@ldelice.vn',     '0901000001', 'ADMIN',      b'1', NOW(), NOW()),
    ('quanly1', '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Trần',     'Quốc Bảo',  'quanly.q1@ldelice.vn', '0901000002', 'QUAN_LY',    b'1', NOW(), NOW()),
    ('quanly2', '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Lê',       'Thu Hà',    'quanly.td@ldelice.vn', '0901000003', 'QUAN_LY',    b'1', NOW(), NOW()),
    ('khach1',  '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Nguyễn',   'Minh Anh',  'minhanh@gmail.com',    '0909111222', 'KHACH_HANG', b'1', NOW(), NOW()),
    ('khach2',  '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Phạm',     'Tuấn Khoa', 'tuankhoa@gmail.com',   '0909333444', 'KHACH_HANG', b'1', NOW(), NOW());

SELECT ma_nguoi_dung INTO @ql1_id FROM nguoi_dung WHERE tai_khoan = 'quanly1' LIMIT 1;
SELECT ma_nguoi_dung INTO @ql2_id FROM nguoi_dung WHERE tai_khoan = 'quanly2' LIMIT 1;
SELECT ma_nguoi_dung INTO @kh1_id FROM nguoi_dung WHERE tai_khoan = 'khach1' LIMIT 1;
SELECT ma_nguoi_dung INTO @kh2_id FROM nguoi_dung WHERE tai_khoan = 'khach2' LIMIT 1;

-- 2. Chi nhánh
INSERT IGNORE INTO chi_nhanh (
    ma_chi_nhanh,
    ten_chi_nhanh,
    dia_chi,
    so_dien_thoai,
    gio_hoat_dong,
    gio_dong_cua,
    so_luong_don,
    anh_chi_nhanh,
    trang_thai
) VALUES
    (1, 'L''Délice – Đồng Khởi (Quận 1)',   '45 Đồng Khởi, Bến Nghé, Quận 1, TP.HCM',       '02838221001', '10:00:00', '22:30:00', 20, 'https://images.unsplash.com/photo-1679312061521-d7d619a8cfb7?w=800&h=600&fit=crop&auto=format', b'1'),
    (2, 'L''Délice – Thảo Điền (Thủ Đức)', '18 Xuân Thủy, Thảo Điền, TP. Thủ Đức, TP.HCM', '02838221002', '10:00:00', '22:30:00', 16, 'https://images.unsplash.com/photo-1687648431656-da99da578d50?w=800&h=600&fit=crop&auto=format', b'1'),
    (3, 'L''Délice – Tràng Tiền (Hoàn Kiếm)', '22 Tràng Tiền, Hoàn Kiếm, Hà Nội',           '02439341003', '10:30:00', '22:30:00', 18, 'https://images.unsplash.com/photo-1602232037779-30b01ac3c457?w=800&h=600&fit=crop&auto=format', b'1');

-- 3. Bàn (6 bàn mỗi chi nhánh; bàn 3 và 9 đang phục vụ hóa đơn hiện tại)
INSERT IGNORE INTO ban (ma_ban, ma_chi_nhanh, trang_thai) VALUES
    (1,  1, b'1'),
    (2,  1, b'1'),
    (3,  1, b'0'),
    (4,  1, b'1'),
    (5,  1, b'1'),
    (6,  1, b'1'),
    (7,  2, b'1'),
    (8,  2, b'1'),
    (9,  2, b'0'),
    (10, 2, b'1'),
    (11, 2, b'1'),
    (12, 2, b'1'),
    (13, 3, b'1'),
    (14, 3, b'1'),
    (15, 3, b'1'),
    (16, 3, b'1'),
    (17, 3, b'1'),
    (18, 3, b'1');

-- 4. Mặt hàng (Món ăn, Thức uống, Dịch vụ)
INSERT IGNORE INTO mat_hang (
    ma_mat_hang,
    ten_mat_hang,
    gia_mat_hang,
    loai_mat_hang,
    anh_minh_hoa
) VALUES
    (1,  'Bò Wagyu Nướng Sốt Tiêu Đen',          680000.00,  'MON_AN',    'https://images.unsplash.com/photo-1750943036999-81e666b2296c?w=700&h=700&fit=crop&auto=format'),
    (2,  'Cá Hồi Na Uy Áp Chảo Sốt Chanh Dây',   420000.00,  'MON_AN',    'https://images.unsplash.com/photo-1750943082231-0d84cfabc4dd?w=500&h=400&fit=crop&auto=format'),
    (3,  'Gan Ngỗng Pháp Áp Chảo',               590000.00,  'MON_AN',    'https://images.unsplash.com/photo-1750943031775-f18a5dba24c3?w=500&h=400&fit=crop&auto=format'),
    (4,  'Súp Nấm Truffle Kem Tươi',             240000.00,  'MON_AN',    'https://images.unsplash.com/photo-1750943041213-db8328856b48?w=500&h=400&fit=crop&auto=format'),
    (5,  'Ức Vịt Pháp Sốt Cam',                  460000.00,  'MON_AN',    'https://images.unsplash.com/photo-1750943082326-ea08709bc2d3?w=500&h=400&fit=crop&auto=format'),
    (6,  'Tôm Hùm Nướng Phô Mai Bơ Tỏi',         890000.00,  'MON_AN',    'https://images.unsplash.com/photo-1701480254009-53c2bf8a82ee?w=300&h=220&fit=crop&auto=format'),
    (7,  'Rượu Vang Đỏ Bordeaux Grand Cru',      1250000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1672858502422-ab27ac933910?w=300&h=220&fit=crop&auto=format'),
    (8,  'Champagne Moët & Chandon',             1850000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1583316175701-0bc5f25a0a44?w=300&h=220&fit=crop&auto=format'),
    (9,  'Cocktail Hoa Hồng L''Délice',          195000.00,  'THUC_UONG', 'https://images.unsplash.com/photo-1672858502748-fb7dc81ef830?w=300&h=220&fit=crop&auto=format'),
    (10, 'Trang Trí Hoa Tươi Bàn Tiệc',          150000.00,  'DICH_VU',   'https://images.unsplash.com/photo-1533787761082-492a5b83e614?w=300&h=220&fit=crop&auto=format'),
    (11, 'Bánh Kem Chúc Mừng Nghệ Thuật',        350000.00,  'DICH_VU',   'https://images.unsplash.com/photo-1698614082118-8e6eaecb08ef?w=300&h=220&fit=crop&auto=format'),
    (12, 'Chụp Ảnh Lưu Niệm Polaroid',           200000.00,  'DICH_VU',   'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=600&h=400&fit=crop&auto=format');

-- 5. Trạng thái mặt hàng theo chi nhánh (36 bản ghi)
INSERT IGNORE INTO trang_thai_mat_hang_chi_nhanh (ma_chi_nhanh, ma_mat_hang, trang_thai_mat_hang) VALUES
    (1, 1, 'DANG_BAN'), (1, 2, 'DANG_BAN'), (1, 3, 'DANG_BAN'), (1, 4, 'DANG_BAN'),
    (1, 5, 'DANG_BAN'), (1, 6, 'DANG_BAN'), (1, 7, 'DANG_BAN'), (1, 8, 'DANG_BAN'),
    (1, 9, 'DANG_BAN'), (1, 10, 'DANG_BAN'), (1, 11, 'DANG_BAN'), (1, 12, 'DANG_BAN'),
    (2, 1, 'DANG_BAN'), (2, 2, 'DANG_BAN'), (2, 3, 'DANG_BAN'), (2, 4, 'DANG_BAN'),
    (2, 5, 'DANG_BAN'), (2, 6, 'HET_HANG'), (2, 7, 'DANG_BAN'), (2, 8, 'DANG_BAN'),
    (2, 9, 'DANG_BAN'), (2, 10, 'DANG_BAN'), (2, 11, 'DANG_BAN'), (2, 12, 'DANG_BAN'),
    (3, 1, 'DANG_BAN'), (3, 2, 'DANG_BAN'), (3, 3, 'DANG_BAN'), (3, 4, 'DANG_BAN'),
    (3, 5, 'DANG_BAN'), (3, 6, 'DANG_BAN'), (3, 7, 'DANG_BAN'), (3, 8, 'HET_HANG'),
    (3, 9, 'DANG_BAN'), (3, 10, 'DANG_BAN'), (3, 11, 'DANG_BAN'), (3, 12, 'DANG_BAN');

-- 6. Đặt lịch mẫu
INSERT IGNORE INTO dat_lich (
    ma_dat_lich,
    ma_khach_hang,
    ma_chi_nhanh,
    so_khach,
    ngay,
    gio,
    ghi_chu,
    trang_thai
) VALUES
    (1, @kh1_id, 1, 4, DATE_ADD(CURDATE(), INTERVAL 1 DAY), '19:00:00', 'Bàn gần cửa sổ, kỷ niệm ngày cưới',        'CHO_XAC_NHAN'),
    (2, @kh2_id, 2, 2, DATE_ADD(CURDATE(), INTERVAL 2 DAY), '18:30:00', 'Không dùng hành tây',                       'DA_XAC_NHAN'),
    (3, @kh1_id, 1, 6, CURDATE(),                           '19:30:00', 'Tiếp đối tác, cần không gian yên tĩnh',     'DANG_PHUC_VU'),
    (4, @kh2_id, 3, 4, DATE_SUB(CURDATE(), INTERVAL 2 DAY), '20:00:00', 'Sinh nhật khách VIP',                       'HOAN_TAT');

-- 7. Đặt món trước theo lịch đặt
INSERT IGNORE INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia) VALUES
    (1, 1,  2, 680000.00),
    (1, 7,  1, 1250000.00),
    (1, 10, 1, 150000.00),
    (2, 2,  2, 420000.00),
    (2, 9,  2, 195000.00),
    (3, 3,  2, 590000.00),
    (3, 6,  1, 890000.00),
    (4, 1,  2, 680000.00),
    (4, 11, 1, 350000.00);

-- 8. Hóa đơn mẫu (3 hóa đơn đã hoàn thành + 2 hóa đơn đang phục vụ tại bàn 3 và bàn 9)
INSERT IGNORE INTO hoa_don (
    ma_hoa_don,
    ma_nhan_vien,
    ma_khach_hang,
    nguon,
    ma_ban,
    trang_thai,
    tong_tien,
    ngay_lap_hoa_don
) VALUES
    (1, @ql1_id, @kh2_id, 'DAT_LICH', 1,  'HOAN_THANH',  3090000.00, DATE_SUB(NOW(), INTERVAL 2 DAY)),
    (2, @ql1_id, NULL,    'VANG_LAI', 2,  'HOAN_THANH',  1690000.00, DATE_SUB(NOW(), INTERVAL 1 DAY)),
    (3, @ql2_id, @kh1_id, 'DAT_LICH', 13, 'HOAN_THANH',  3980000.00, DATE_SUB(NOW(), INTERVAL 3 DAY)),
    (4, @ql1_id, @kh1_id, 'DAT_LICH', 3,  'DANG_PHUC_VU', 2070000.00, NOW()),
    (5, @ql2_id, NULL,    'VANG_LAI', 9,  'DANG_PHUC_VU', 1070000.00, NOW());

-- 9. Chi tiết hóa đơn (tổng mỗi hóa đơn khớp chính xác với cột tong_tien ở bảng hoa_don)
INSERT IGNORE INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia) VALUES
    (1, 1,  2, 680000.00),
    (1, 4,  2, 240000.00),
    (1, 7,  1, 1250000.00),
    (2, 2,  2, 420000.00),
    (2, 5,  1, 460000.00),
    (2, 9,  2, 195000.00),
    (3, 6,  2, 890000.00),
    (3, 8,  1, 1850000.00),
    (3, 11, 1, 350000.00),
    (4, 3,  2, 590000.00),
    (4, 6,  1, 890000.00),
    (5, 1,  1, 680000.00),
    (5, 9,  2, 195000.00);
