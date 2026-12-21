-- =============================================================================
-- Performance Test Seed Data cho hệ thống Quản Lý Nhà Hàng (L'DÉLICE)
-- Mật khẩu mặc định cho tất cả tài khoản: 12345678
--
-- Quy mô dữ liệu (~70,000+ bản ghi tự nhiên, phân bổ đều trong 24 tháng):
--   - chi_nhanh                    :      6 chi nhánh (TP.HCM, Hà Nội, Đà Nẵng)
--   - ban                          :     72 bàn (12 bàn / chi nhánh)
--   - mat_hang                     :     30 mặt hàng (16 món ăn, 9 đồ uống, 5 dịch vụ)
--   - trang_thai_mat_hang_chi_nhanh:    180 bản ghi
--   - nguoi_dung                   :    500 tài khoản (2 ADMIN, 18 QUAN_LY, 480 KHACH_HANG)
--   - hoa_don                      : 12,000 hóa đơn (11,988 lịch sử + 12 đang phục vụ)
--   - chi_tiet_hoa_don             : ~44,000 dòng chi tiết (khớp chính xác hoa_don.tong_tien)
--   - dat_lich                     :  6,600 lịch đặt (quá khứ + 12 đang phục vụ + 188 sắp tới)
--   - dat_mon                      : ~13,600 món đặt trước
--
-- CẢNH BÁO: Script sẽ TRUNCATE toàn bộ dữ liệu hiện tại để tạo baseline sạch.
-- =============================================================================

SET NAMES utf8mb4;
SET autocommit = 0;

-- 0. Reset sạch toàn bộ bảng theo đúng thứ tự khóa ngoại
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE chi_tiet_hoa_don;
TRUNCATE TABLE hoa_don;
TRUNCATE TABLE dat_mon;
TRUNCATE TABLE dat_lich;
TRUNCATE TABLE trang_thai_mat_hang_chi_nhanh;
TRUNCATE TABLE ban;
TRUNCATE TABLE mat_hang;
TRUNCATE TABLE chi_nhanh;
TRUNCATE TABLE refresh_token;
TRUNCATE TABLE nguoi_dung;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. Bảng chuỗi số tạm 1..12000 (không dùng đệ quy để tránh giới hạn cte_max_recursion_depth)
DROP TEMPORARY TABLE IF EXISTS _seed_seq;
CREATE TEMPORARY TABLE _seed_seq (
    n INT NOT NULL PRIMARY KEY
) ENGINE=InnoDB;

INSERT INTO _seed_seq (n)
SELECT seq_n
FROM (
    SELECT d4.d * 10000 + d3.d * 1000 + d2.d * 100 + d1.d * 10 + d0.d + 1 AS seq_n
    FROM (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d0
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d1
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d2
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d3
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1) d4
) nums
WHERE seq_n <= 12000;

-- 2. Chi nhánh (6 chi nhánh)
INSERT INTO chi_nhanh (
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
    (1, 'L''Délice – Đồng Khởi (Quận 1)',    '45 Đồng Khởi, Bến Nghé, Quận 1, TP.HCM',       '02838221001', '10:00:00', '22:30:00', 24, 'https://images.unsplash.com/photo-1679312061521-d7d619a8cfb7?w=800&h=600&fit=crop&auto=format', b'1'),
    (2, 'L''Délice – Thảo Điền (Thủ Đức)',  '18 Xuân Thủy, Thảo Điền, TP. Thủ Đức, TP.HCM', '02838221002', '10:00:00', '22:30:00', 20, 'https://images.unsplash.com/photo-1687648431656-da99da578d50?w=800&h=600&fit=crop&auto=format', b'1'),
    (3, 'L''Délice – Tràng Tiền (Hoàn Kiếm)', '22 Tràng Tiền, Hoàn Kiếm, Hà Nội',           '02439341003', '10:30:00', '22:30:00', 22, 'https://images.unsplash.com/photo-1602232037779-30b01ac3c457?w=800&h=600&fit=crop&auto=format', b'1'),
    (4, 'L''Délice – Phú Mỹ Hưng (Quận 7)', '105 Nguyễn Đức Cảnh, Tân Phong, Quận 7, TP.HCM', '02838221004', '10:00:00', '22:30:00', 20, 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800&h=600&fit=crop&auto=format', b'1'),
    (5, 'L''Délice – Tây Hồ (Hà Nội)',      '68 Quảng An, Tây Hồ, Hà Nội',                   '02439341005', '10:30:00', '22:30:00', 18, 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=800&h=600&fit=crop&auto=format', b'1'),
    (6, 'L''Délice – Bạch Đằng (Đà Nẵng)',  '120 Bạch Đằng, Hải Châu, Đà Nẵng',              '02363881006', '10:00:00', '22:30:00', 18, 'https://images.unsplash.com/photo-1552566626-52f8b828add9?w=800&h=600&fit=crop&auto=format', b'1');

-- 3. Bàn (72 bàn = 12 bàn / chi nhánh; 2 bàn đầu mỗi chi nhánh đang có khách = 12 bàn b'0')
INSERT INTO ban (ma_ban, ma_chi_nhanh, trang_thai)
SELECT
    n AS ma_ban,
    FLOOR((n - 1) / 12) + 1 AS ma_chi_nhanh,
    IF(((n - 1) % 12) < 2, b'0', b'1') AS trang_thai
FROM _seed_seq
WHERE n <= 72;

-- 4. Mặt hàng (30 mặt hàng: 16 món ăn, 9 thức uống, 5 dịch vụ)
INSERT INTO mat_hang (ma_mat_hang, ten_mat_hang, gia_mat_hang, loai_mat_hang, anh_minh_hoa) VALUES
    (1,  'Bò Wagyu Nướng Sốt Tiêu Đen',           680000.00, 'MON_AN',    'https://images.unsplash.com/photo-1750943036999-81e666b2296c?w=700&h=700&fit=crop&auto=format'),
    (2,  'Cá Hồi Na Uy Áp Chảo Sốt Chanh Dây',    420000.00, 'MON_AN',    'https://images.unsplash.com/photo-1750943082231-0d84cfabc4dd?w=500&h=400&fit=crop&auto=format'),
    (3,  'Gan Ngỗng Pháp Áp Chảo',                590000.00, 'MON_AN',    'https://images.unsplash.com/photo-1750943031775-f18a5dba24c3?w=500&h=400&fit=crop&auto=format'),
    (4,  'Súp Nấm Truffle Kem Tươi',              240000.00, 'MON_AN',    'https://images.unsplash.com/photo-1750943041213-db8328856b48?w=500&h=400&fit=crop&auto=format'),
    (5,  'Ức Vịt Pháp Sốt Cam',                   460000.00, 'MON_AN',    'https://images.unsplash.com/photo-1750943082326-ea08709bc2d3?w=500&h=400&fit=crop&auto=format'),
    (6,  'Tôm Hùm Nướng Phô Mai Bơ Tỏi',          890000.00, 'MON_AN',    'https://images.unsplash.com/photo-1701480254009-53c2bf8a82ee?w=500&h=400&fit=crop&auto=format'),
    (7,  'Sườn Cừu Úc Nướng Thảo Mộc',            640000.00, 'MON_AN',    'https://images.unsplash.com/photo-1544025162-d76694265947?w=500&h=400&fit=crop&auto=format'),
    (8,  'Bào Ngư Sốt Dầu Hào Nấm Đông Cô',       760000.00, 'MON_AN',    'https://images.unsplash.com/photo-1559737558-2f5a35f4523b?w=500&h=400&fit=crop&auto=format'),
    (9,  'Mỳ Ý Tôm Hùm Sốt Kem Cay',              390000.00, 'MON_AN',    'https://images.unsplash.com/photo-1563379926898-05f4575a45d8?w=500&h=400&fit=crop&auto=format'),
    (10, 'Salad Burrata & Cà Chua Bi Hữu Cơ',     220000.00, 'MON_AN',    'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&h=400&fit=crop&auto=format'),
    (11, 'Sò Điệp Hokkaido Áp Chảo Bơ Nâu',       520000.00, 'MON_AN',    'https://images.unsplash.com/photo-1599084993091-1cb5c0721cc6?w=500&h=400&fit=crop&auto=format'),
    (12, 'Risotto Nấm Rừng & Phô Mai Parmigiano', 340000.00, 'MON_AN',    'https://images.unsplash.com/photo-1476124369491-e7addf5db371?w=500&h=400&fit=crop&auto=format'),
    (13, 'Bò Tomahawk Dát Vàng (Phần 2 Người)',  1280000.00, 'MON_AN',    'https://images.unsplash.com/photo-1558030006-450675393462?w=500&h=400&fit=crop&auto=format'),
    (14, 'Cá Tuyết Đại Tây Dương Hấp Gừng Xì Dầu',560000.00, 'MON_AN',    'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=500&h=400&fit=crop&auto=format'),
    (15, 'Bánh Tiramisu Cổ Điển Ý',              165000.00, 'MON_AN',    'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=500&h=400&fit=crop&auto=format'),
    (16, 'Crème Brûlée Vani Madagascar',          175000.00, 'MON_AN',    'https://images.unsplash.com/photo-1470124182917-cc6e71b22ecc?w=500&h=400&fit=crop&auto=format'),
    (17, 'Rượu Vang Đỏ Bordeaux Grand Cru',       1250000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1672858502422-ab27ac933910?w=400&h=300&fit=crop&auto=format'),
    (18, 'Champagne Moët & Chandon',             1850000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1583316175701-0bc5f25a0a44?w=400&h=300&fit=crop&auto=format'),
    (19, 'Cocktail Hoa Hồng L''Délice',           195000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1672858502748-fb7dc81ef830?w=400&h=300&fit=crop&auto=format'),
    (20, 'Rượu Vang Trắng Sauvignon Blanc',       980000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?w=400&h=300&fit=crop&auto=format'),
    (21, 'Mocktail Cam Đỏ & Húng Lủi',            125000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=400&h=300&fit=crop&auto=format'),
    (22, 'Trà Đào Cam Sả Ủ Lạnh',                  85000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=400&h=300&fit=crop&auto=format'),
    (23, 'Nước Ép Dưa Hấu Bạc Hà Tươi',            95000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1536935338788-846bb9981813?w=400&h=300&fit=crop&auto=format'),
    (24, 'Nước Khoáng Ý San Pellegrino (750ml)',   110000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=400&h=300&fit=crop&auto=format'),
    (25, 'Cà Phê Espresso Đá Xay Kem Sữa',         65000.00, 'THUC_UONG', 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=400&h=300&fit=crop&auto=format'),
    (26, 'Trang Trí Hoa Tươi Bàn Tiệc',           150000.00, 'DICH_VU',   'https://images.unsplash.com/photo-1533787761082-492a5b83e614?w=400&h=300&fit=crop&auto=format'),
    (27, 'Bánh Kem Chúc Mừng Nghệ Thuật',         350000.00, 'DICH_VU',   'https://images.unsplash.com/photo-1698614082118-8e6eaecb08ef?w=400&h=300&fit=crop&auto=format'),
    (28, 'Chụp Ảnh Lưu Niệm Polaroid',            200000.00, 'DICH_VU',   'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=600&h=400&fit=crop&auto=format'),
    (29, 'Phòng VIP Riêng Tư & Âm Thanh',         850000.00, 'DICH_VU',   'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=600&h=400&fit=crop&auto=format'),
    (30, 'Nhạc Công Violin Phục Vụ Tại Bàn',     1500000.00, 'DICH_VU',   'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?w=600&h=400&fit=crop&auto=format');

-- 5. Trạng thái mặt hàng theo chi nhánh (6 x 30 = 180 bản ghi: ~92% DANG_BAN, ~5% HET_HANG, ~3% NGUNG_BAN)
INSERT INTO trang_thai_mat_hang_chi_nhanh (ma_chi_nhanh, ma_mat_hang, trang_thai_mat_hang)
SELECT
    cn.ma_chi_nhanh,
    mh.ma_mat_hang,
    CASE
        WHEN (CRC32(CONCAT('ttmh-', cn.ma_chi_nhanh, '-', mh.ma_mat_hang)) % 100) < 92 THEN 'DANG_BAN'
        WHEN (CRC32(CONCAT('ttmh-', cn.ma_chi_nhanh, '-', mh.ma_mat_hang)) % 100) < 97 THEN 'HET_HANG'
        ELSE 'NGUNG_BAN'
    END AS trang_thai_mat_hang
FROM chi_nhanh cn
CROSS JOIN mat_hang mh;

-- 6. Người dùng (500 tài khoản: giữ 5 tài khoản mẫu ở ID 1..5 + 1 ADMIN + 16 QUAN_LY + 478 KHACH_HANG)
INSERT INTO nguoi_dung (
    ma_nguoi_dung,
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
    (1, 'admin',   '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Quản Trị', 'Hệ Thống',  'admin@ldelice.vn',     '0901000001', 'ADMIN',      b'1', DATE_SUB(NOW(), INTERVAL 730 DAY), DATE_SUB(NOW(), INTERVAL 730 DAY)),
    (2, 'quanly1', '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Trần',     'Quốc Bảo',  'quanly.q1@ldelice.vn', '0901000002', 'QUAN_LY',    b'1', DATE_SUB(NOW(), INTERVAL 730 DAY), DATE_SUB(NOW(), INTERVAL 730 DAY)),
    (3, 'quanly2', '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Lê',       'Thu Hà',    'quanly.td@ldelice.vn', '0901000003', 'QUAN_LY',    b'1', DATE_SUB(NOW(), INTERVAL 730 DAY), DATE_SUB(NOW(), INTERVAL 730 DAY)),
    (4, 'khach1',  '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Nguyễn',   'Minh Anh',  'minhanh@gmail.com',    '0909111222', 'KHACH_HANG', b'1', DATE_SUB(NOW(), INTERVAL 680 DAY), DATE_SUB(NOW(), INTERVAL 680 DAY)),
    (5, 'khach2',  '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Phạm',     'Tuấn Khoa', 'tuankhoa@gmail.com',   '0909333444', 'KHACH_HANG', b'1', DATE_SUB(NOW(), INTERVAL 650 DAY), DATE_SUB(NOW(), INTERVAL 650 DAY)),
    (6, 'admin2',  '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.', 'Nguyễn',   'Hoàng Long','admin2@ldelice.vn',    '0901000004', 'ADMIN',      b'1', DATE_SUB(NOW(), INTERVAL 700 DAY), DATE_SUB(NOW(), INTERVAL 700 DAY));

-- IDs 7..22: 16 QUAN_LY bổ sung (tổng 18 quản lý = 3 người / chi nhánh)
INSERT INTO nguoi_dung (
    ma_nguoi_dung,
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
)
SELECT
    n AS ma_nguoi_dung,
    CONCAT('quanly', n - 4) AS tai_khoan,
    '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.' AS mat_khau,
    ELT(1 + (n % 8), 'Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Vũ', 'Đặng', 'Bùi') AS ho,
    ELT(1 + (n % 16), 'Gia Hưng', 'Minh Trí', 'Ngọc Diệp', 'Quang Minh', 'Thảo Nguyên', 'Đức Anh', 'Phương Uyên', 'Thanh Tùng', 'Hoài Nam', 'Bảo Trâm', 'Tuấn Anh', 'Khánh Vân', 'Hữu Phước', 'Lan Phương', 'Việt Hoàng', 'Mai Chi') AS ten,
    CONCAT('quanly', n - 4, '@ldelice.vn') AS email,
    CONCAT('0901', LPAD(n, 6, '0')) AS so_dien_thoai,
    'QUAN_LY' AS vai_tro,
    b'1' AS trang_thai,
    DATE_SUB(NOW(), INTERVAL (600 + (n % 120)) DAY) AS ngay_tao,
    DATE_SUB(NOW(), INTERVAL (600 + (n % 120)) DAY) AS ngay_cap_nhat
FROM _seed_seq
WHERE n BETWEEN 7 AND 22;

-- IDs 23..500: 478 KHACH_HANG bổ sung (tổng 480 khách hàng: IDs 4, 5, 23..500)
INSERT INTO nguoi_dung (
    ma_nguoi_dung,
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
)
SELECT
    n AS ma_nguoi_dung,
    CONCAT('khach', n - 20) AS tai_khoan,
    '$2a$10$gY5T/M7zf6iiJTfOW/4feOWt3VtpilctijD9cl5PYoJmbI./UBJU.' AS mat_khau,
    ELT(1 + (CRC32(CONCAT('ho-', n)) % 16),
        'Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Huỳnh', 'Phan', 'Vũ',
        'Võ', 'Đặng', 'Bùi', 'Đỗ', 'Hồ', 'Ngô', 'Dương', 'Lý') AS ho,
    ELT(1 + (CRC32(CONCAT('ten-', n)) % 24),
        'Minh Anh', 'Tuấn Kiệt', 'Thảo Vy', 'Gia Huy', 'Bảo Ngọc', 'Quốc Anh',
        'Khánh Linh', 'Hoàng Nam', 'Phương Nhi', 'Đức Thịnh', 'Thanh Trúc', 'Anh Khoa',
        'Ngọc Hân', 'Văn Hùng', 'Mỹ Duyên', 'Trung Hiếu', 'Thùy Dương', 'Nhật Minh',
        'Kim Ngân', 'Hải Đăng', 'Lan Hương', 'Thành Đạt', 'Yến Nhi', 'Quang Vinh') AS ten,
    CONCAT(
        ELT(1 + (CRC32(CONCAT('em-', n)) % 12),
            'an', 'binh', 'chi', 'dung', 'giang', 'ha', 'huy', 'khanh', 'linh', 'minh', 'nam', 'phuong'),
        '.', n, '@',
        ELT(1 + (CRC32(CONCAT('dom-', n)) % 3), 'gmail.com', 'outlook.com', 'yahoo.com')
    ) AS email,
    CONCAT(
        ELT(1 + (n % 5), '091', '093', '097', '098', '086'),
        LPAD(1000000 + n * 137, 7, '0')
    ) AS so_dien_thoai,
    'KHACH_HANG' AS vai_tro,
    IF((CRC32(CONCAT('ust-', n)) % 100) < 96, b'1', b'0') AS trang_thai,
    DATE_SUB(NOW(), INTERVAL (15 + (CRC32(CONCAT('uday-', n)) % 715)) DAY) AS ngay_tao,
    DATE_SUB(NOW(), INTERVAL (1 + (CRC32(CONCAT('uupd-', n)) % 14)) DAY) AS ngay_cap_nhat
FROM _seed_seq
WHERE n BETWEEN 23 AND 500;

-- Bảng ánh xạ nhân viên quản lý theo chi nhánh (3 người / chi nhánh)
DROP TEMPORARY TABLE IF EXISTS _seed_staff;
CREATE TEMPORARY TABLE _seed_staff (
    branch_id INT NOT NULL,
    slot INT NOT NULL,
    staff_id INT NOT NULL,
    PRIMARY KEY (branch_id, slot)
) ENGINE=InnoDB;

INSERT INTO _seed_staff (branch_id, slot, staff_id) VALUES
    (1, 0, 2),  (1, 1, 7),  (1, 2, 8),
    (2, 0, 3),  (2, 1, 9),  (2, 2, 10),
    (3, 0, 11), (3, 1, 12), (3, 2, 13),
    (4, 0, 14), (4, 1, 15), (4, 2, 16),
    (5, 0, 17), (5, 1, 18), (5, 2, 19),
    (6, 0, 20), (6, 1, 21), (6, 2, 22);

-- 7. Hóa đơn (12,000 hóa đơn: 11,988 lịch sử phân bổ tự nhiên theo mùa/ngày/giờ + 12 đang phục vụ)
DROP TEMPORARY TABLE IF EXISTS _seed_hd_stage;
CREATE TEMPORARY TABLE _seed_hd_stage (
    n INT NOT NULL PRIMARY KEY,
    branch_id INT NOT NULL,
    staff_slot INT NOT NULL,
    cust_id INT NULL,
    nguon VARCHAR(20) NOT NULL,
    table_id INT NOT NULL,
    trang_thai VARCHAR(20) NOT NULL,
    ngay_lap DATETIME NOT NULL
) ENGINE=InnoDB;

INSERT INTO _seed_hd_stage (n, branch_id, staff_slot, cust_id, nguon, table_id, trang_thai, ngay_lap)
SELECT
    n,
    branch_id,
    CRC32(CONCAT('stf-', n)) % 3 AS staff_slot,
    CASE
        WHEN nguon = 'DAT_LICH' OR (CRC32(CONCAT('vlcust-', n)) % 100) < 20 THEN
            CASE
                WHEN cust_idx = 0 THEN 4
                WHEN cust_idx = 1 THEN 5
                ELSE cust_idx + 21
            END
        ELSE NULL
    END AS cust_id,
    nguon,
    (branch_id - 1) * 12 + 1 + (CRC32(CONCAT('tbl-', n)) % 12) AS table_id,
    CASE
        WHEN final_day = 0 AND (CRC32(CONCAT('hdtoday-', n)) % 100) < 35 THEN 'DANG_XU_LY'
        WHEN final_day = 1 AND (CRC32(CONCAT('hdyest-', n)) % 100) < 25 THEN 'DANG_XU_LY'
        WHEN (CRC32(CONCAT('hdst-', n)) % 100) < 92 THEN 'HOAN_THANH'
        ELSE 'DA_HUY'
    END AS trang_thai,
    IF(
        TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL final_day DAY), order_time) > NOW(),
        DATE_SUB(TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL final_day DAY), order_time), INTERVAL 1 DAY),
        TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL final_day DAY), order_time)
    ) AS ngay_lap
FROM (
    SELECT
        n,
        branch_id,
        nguon,
        -- Trọng số khách hàng trong 480 khách (0..479): 45% nhóm 96 VIP, 40% nhóm 240 vừa, 15% nhóm 144 ít đến
        CASE
            WHEN (CRC32(CONCAT('ctier-', n)) % 100) < 45 THEN (CRC32(CONCAT('cid-', n)) % 96)
            WHEN (CRC32(CONCAT('ctier-', n)) % 100) < 85 THEN 96 + (CRC32(CONCAT('cid-', n)) % 240)
            ELSE 336 + (CRC32(CONCAT('cid-', n)) % 144)
        END AS cust_idx,
        -- Đẩy nhẹ ~25% đơn Thứ 2..5 về cuối tuần (Thứ 6..CN) để tạo đỉnh cuối tuần tự nhiên
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL raw_day DAY)) IN (2, 3, 4, 5)
                 AND raw_day >= 3
                 AND (CRC32(CONCAT('wknd-', n)) % 100) < 25
            THEN GREATEST(0, raw_day - (1 + (CRC32(CONCAT('wkshift-', n)) % 3)))
            ELSE raw_day
        END AS final_day,
        -- Giờ cao điểm ăn uống: 35% trưa (11:00-14:29), 10% chiều (14:30-17:29), 55% tối (17:30-22:14)
        CASE
            WHEN (CRC32(CONCAT('slot-', n)) % 100) < 35 THEN
                SEC_TO_TIME(11 * 3600 + (CRC32(CONCAT('min-', n)) % 210) * 60 + (CRC32(CONCAT('sec-', n)) % 60))
            WHEN (CRC32(CONCAT('slot-', n)) % 100) < 45 THEN
                SEC_TO_TIME(14 * 3600 + 30 * 60 + (CRC32(CONCAT('min-', n)) % 180) * 60 + (CRC32(CONCAT('sec-', n)) % 60))
            ELSE
                SEC_TO_TIME(17 * 3600 + 30 * 60 + (CRC32(CONCAT('min-', n)) % 285) * 60 + (CRC32(CONCAT('sec-', n)) % 60))
        END AS order_time
    FROM (
        SELECT
            n,
            -- Phân bổ 6 chi nhánh theo trọng số tự nhiên: 22% / 18% / 19% / 16% / 13% / 12%
            CASE
                WHEN (CRC32(CONCAT('br-', n)) % 100) < 22 THEN 1
                WHEN (CRC32(CONCAT('br-', n)) % 100) < 40 THEN 2
                WHEN (CRC32(CONCAT('br-', n)) % 100) < 59 THEN 3
                WHEN (CRC32(CONCAT('br-', n)) % 100) < 75 THEN 4
                WHEN (CRC32(CONCAT('br-', n)) % 100) < 88 THEN 5
                ELSE 6
            END AS branch_id,
            IF((CRC32(CONCAT('src-', n)) % 100) < 55, 'DAT_LICH', 'VANG_LAI') AS nguon,
            -- Trải đều 730 ngày gần nhất với xu hướng tăng nhẹ theo thời gian (POW 1.15)
            FLOOR(730 * POW((CRC32(CONCAT('day-', n)) % 10000) / 10000.0, 1.15)) AS raw_day
        FROM _seed_seq
        WHERE n <= 11988
    ) base_hd
) calc_hd;

INSERT INTO hoa_don (
    ma_hoa_don,
    ma_nhan_vien,
    ma_khach_hang,
    nguon,
    ma_ban,
    trang_thai,
    tong_tien,
    ngay_lap_hoa_don
)
SELECT
    s.n AS ma_hoa_don,
    st.staff_id AS ma_nhan_vien,
    s.cust_id AS ma_khach_hang,
    s.nguon,
    s.table_id AS ma_ban,
    s.trang_thai,
    0.00 AS tong_tien,
    s.ngay_lap AS ngay_lap_hoa_don
FROM _seed_hd_stage s
JOIN _seed_staff st ON st.branch_id = s.branch_id AND st.slot = s.staff_slot;

DROP TEMPORARY TABLE IF EXISTS _seed_hd_stage;

-- 12 hóa đơn đang phục vụ tại 12 bàn có trang_thai = b'0' (2 bàn mỗi chi nhánh)
INSERT INTO hoa_don (
    ma_hoa_don,
    ma_nhan_vien,
    ma_khach_hang,
    nguon,
    ma_ban,
    trang_thai,
    tong_tien,
    ngay_lap_hoa_don
)
SELECT
    s.n AS ma_hoa_don,
    st.staff_id AS ma_nhan_vien,
    IF((s.n % 2) = 1,
       CASE
           WHEN (s.n % 12) = 0 THEN 4
           WHEN (s.n % 12) = 1 THEN 5
           ELSE 23 + ((s.n - 11989) * 17) % 478
       END,
       NULL) AS ma_khach_hang,
    IF((s.n % 2) = 1, 'DAT_LICH', 'VANG_LAI') AS nguon,
    (FLOOR((s.n - 11989) / 2) * 12) + ((s.n - 11989) % 2) + 1 AS ma_ban,
    'DANG_PHUC_VU' AS trang_thai,
    0.00 AS tong_tien,
    DATE_SUB(NOW(), INTERVAL (15 + ((s.n - 11989) * 10)) MINUTE) AS ngay_lap_hoa_don
FROM _seed_seq s
JOIN _seed_staff st
    ON st.branch_id = FLOOR((s.n - 11989) / 2) + 1
   AND st.slot = (s.n - 11989) % 3
WHERE s.n BETWEEN 11989 AND 12000;

-- 8. Chi tiết hóa đơn (~44,000 bản ghi, khớp đơn giá thực từ bảng mat_hang)
-- Pass 1 (100%): Món ăn chính #1 (ID 1..16)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('q1-', s.n)) % 3) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 1 + (CRC32(CONCAT('d1-', s.n)) % 16);

-- Pass 2 (85%): Món ăn #2 (ID 1..16, offset 1..15 đảm bảo khác Món #1)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('q2-', s.n)) % 3) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh
    ON mh.ma_mat_hang = 1 + (((CRC32(CONCAT('d1-', s.n)) % 16) + 1 + (CRC32(CONCAT('d2off-', s.n)) % 15)) % 16)
WHERE (CRC32(CONCAT('hasd2-', s.n)) % 100) < 85;

-- Pass 3 (42%): Món ăn #3 (ID 1..16, bỏ qua nếu trùng với Món #1 hoặc #2)
INSERT IGNORE INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('q3-', s.n)) % 2) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 1 + (CRC32(CONCAT('d3-', s.n)) % 16)
WHERE (CRC32(CONCAT('hasd3-', s.n)) % 100) < 42;

-- Pass 4 (90%): Thức uống #1 (ID 17..25)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('q4-', s.n)) % 4) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 17 + (CRC32(CONCAT('dr1-', s.n)) % 9)
WHERE (CRC32(CONCAT('hasdr1-', s.n)) % 100) < 90;

-- Pass 5 (30%): Thức uống #2 (ID 17..25, offset 1..8 đảm bảo khác Thức uống #1)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('q5-', s.n)) % 2) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh
    ON mh.ma_mat_hang = 17 + (((CRC32(CONCAT('dr1-', s.n)) % 9) + 1 + (CRC32(CONCAT('dr2off-', s.n)) % 8)) % 9)
WHERE (CRC32(CONCAT('hasdr2-', s.n)) % 100) < 30;

-- Pass 6 (22%): Dịch vụ đi kèm (ID 26..30)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_hoa_don,
    mh.ma_mat_hang,
    1 AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 26 + (CRC32(CONCAT('sv-', s.n)) % 5)
WHERE (CRC32(CONCAT('hassv-', s.n)) % 100) < 22;

-- Đồng bộ chính xác hoa_don.tong_tien theo SUM(so_luong * don_gia) từ chi_tiet_hoa_don
UPDATE hoa_don h
JOIN (
    SELECT ma_hoa_don, SUM(so_luong * don_gia) AS calc_total
    FROM chi_tiet_hoa_don
    GROUP BY ma_hoa_don
) c ON c.ma_hoa_don = h.ma_hoa_don
SET h.tong_tien = c.calc_total;

-- 9. Đặt lịch (6,600 lịch đặt: 6,400 lịch sử quá khứ + 12 đang phục vụ hôm nay + 188 sắp tới)
DROP TEMPORARY TABLE IF EXISTS _seed_dl_stage;
CREATE TEMPORARY TABLE _seed_dl_stage (
    n INT NOT NULL PRIMARY KEY,
    cust_id INT NOT NULL,
    branch_id INT NOT NULL,
    so_khach INT NOT NULL,
    ngay DATE NOT NULL,
    gio TIME NOT NULL,
    ghi_chu VARCHAR(255) NULL,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB;

INSERT INTO _seed_dl_stage (n, cust_id, branch_id, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    n,
    CASE
        WHEN cust_idx = 0 THEN 4
        WHEN cust_idx = 1 THEN 5
        ELSE cust_idx + 21
    END AS cust_id,
    branch_id,
    ELT(1 + (CRC32(CONCAT('dl-guests-', n)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12) AS so_khach,
    CASE
        WHEN n <= 6400 THEN DATE_SUB(CURDATE(), INTERVAL final_past_day DAY)
        WHEN n <= 6412 THEN CURDATE()
        ELSE DATE_ADD(CURDATE(), INTERVAL (1 + (CRC32(CONCAT('dl-fut-', n)) % 14)) DAY)
    END AS ngay,
    ELT(1 + (CRC32(CONCAT('dl-time-', n)) % 12),
        '11:00:00', '11:30:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:30:00', '19:00:00', '19:30:00', '20:00:00', '20:30:00') AS gio,
    IF((CRC32(CONCAT('dl-hasnote-', n)) % 100) < 65,
        ELT(1 + (CRC32(CONCAT('dl-note-', n)) % 10),
            'Bàn gần cửa sổ, không gian thoáng',
            'Kỷ niệm ngày cưới, nhờ chuẩn bị hoa',
            'Tiếp đối tác, cần khu vực yên tĩnh',
            'Có trẻ nhỏ, cần ghế em bé',
            'Không dùng hành tây và tỏi',
            'Sinh nhật khách hàng, mang bánh kem lên sau món chính',
            'Khách ăn kiêng ít dầu mỡ',
            'Ưu tiên bàn góc riêng tư',
            'Đặt tiệc công ty cuối tháng',
            'Đến đúng giờ, giữ bàn giúp 15 phút'),
        NULL) AS ghi_chu,
    CASE
        WHEN n <= 6400 THEN
            CASE
                WHEN (CRC32(CONCAT('dl-pst-', n)) % 100) < 78 THEN 'HOAN_TAT'
                WHEN (CRC32(CONCAT('dl-pst-', n)) % 100) < 92 THEN 'DA_HUY'
                ELSE 'VANG_MAT'
            END
        WHEN n <= 6412 THEN 'DANG_PHUC_VU'
        ELSE
            CASE
                WHEN (CRC32(CONCAT('dl-fst-', n)) % 100) < 55 THEN 'DA_XAC_NHAN'
                WHEN (CRC32(CONCAT('dl-fst-', n)) % 100) < 93 THEN 'CHO_XAC_NHAN'
                ELSE 'DA_HUY'
            END
    END AS trang_thai
FROM (
    SELECT
        n,
        CASE
            WHEN n BETWEEN 6401 AND 6412 THEN FLOOR((n - 6401) / 2) + 1
            WHEN (CRC32(CONCAT('dl-br-', n)) % 100) < 22 THEN 1
            WHEN (CRC32(CONCAT('dl-br-', n)) % 100) < 40 THEN 2
            WHEN (CRC32(CONCAT('dl-br-', n)) % 100) < 59 THEN 3
            WHEN (CRC32(CONCAT('dl-br-', n)) % 100) < 75 THEN 4
            WHEN (CRC32(CONCAT('dl-br-', n)) % 100) < 88 THEN 5
            ELSE 6
        END AS branch_id,
        CASE
            WHEN (CRC32(CONCAT('dl-ctier-', n)) % 100) < 45 THEN (CRC32(CONCAT('dl-cid-', n)) % 96)
            WHEN (CRC32(CONCAT('dl-ctier-', n)) % 100) < 85 THEN 96 + (CRC32(CONCAT('dl-cid-', n)) % 240)
            ELSE 336 + (CRC32(CONCAT('dl-cid-', n)) % 144)
        END AS cust_idx,
        -- Ngày quá khứ luôn >= 1 (luôn < CURDATE()) để job tự động không đánh dấu VANG_MAT nhầm
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL raw_past_day DAY)) IN (2, 3, 4, 5)
                 AND raw_past_day >= 4
                 AND (CRC32(CONCAT('dl-wknd-', n)) % 100) < 25
            THEN GREATEST(1, raw_past_day - (1 + (CRC32(CONCAT('dl-wkshift-', n)) % 3)))
            ELSE raw_past_day
        END AS final_past_day
    FROM (
        SELECT
            n,
            1 + FLOOR(730 * POW((CRC32(CONCAT('dl-day-', n)) % 10000) / 10000.0, 1.15)) AS raw_past_day
        FROM _seed_seq
        WHERE n <= 6600
    ) base_dl
) calc_dl;

INSERT INTO dat_lich (
    ma_dat_lich,
    ma_khach_hang,
    ma_chi_nhanh,
    so_khach,
    ngay,
    gio,
    ghi_chu,
    trang_thai
)
SELECT
    n AS ma_dat_lich,
    cust_id AS ma_khach_hang,
    branch_id AS ma_chi_nhanh,
    so_khach,
    ngay,
    gio,
    ghi_chu,
    trang_thai
FROM _seed_dl_stage;

DROP TEMPORARY TABLE IF EXISTS _seed_dl_stage;

-- 10. Đặt món trước theo lịch đặt (~75% lịch đặt có chọn món trước: ~13,600 dòng)
-- Pass 1: Món ăn #1
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_dat_lich,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('dmq1-', s.n)) % 3) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 1 + (CRC32(CONCAT('dmd1-', s.n)) % 16)
WHERE s.n <= 6600
  AND (CRC32(CONCAT('dm-has-', s.n)) % 100) < 75;

-- Pass 2 (70% của nhóm đặt món): Món ăn #2 (khác Món #1)
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_dat_lich,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('dmq2-', s.n)) % 2) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh
    ON mh.ma_mat_hang = 1 + (((CRC32(CONCAT('dmd1-', s.n)) % 16) + 1 + (CRC32(CONCAT('dmd2off-', s.n)) % 15)) % 16)
WHERE s.n <= 6600
  AND (CRC32(CONCAT('dm-has-', s.n)) % 100) < 75
  AND (CRC32(CONCAT('dm-has2-', s.n)) % 100) < 70;

-- Pass 3 (80% của nhóm đặt món): Thức uống #1
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_dat_lich,
    mh.ma_mat_hang,
    1 + (CRC32(CONCAT('dmq3-', s.n)) % 4) AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 17 + (CRC32(CONCAT('dmdr1-', s.n)) % 9)
WHERE s.n <= 6600
  AND (CRC32(CONCAT('dm-has-', s.n)) % 100) < 75
  AND (CRC32(CONCAT('dm-hasdr-', s.n)) % 100) < 80;

-- Pass 4 (25% của nhóm đặt món): Dịch vụ đi kèm
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    s.n AS ma_dat_lich,
    mh.ma_mat_hang,
    1 AS so_luong,
    mh.gia_mat_hang AS don_gia
FROM _seed_seq s
JOIN mat_hang mh ON mh.ma_mat_hang = 26 + (CRC32(CONCAT('dmsv-', s.n)) % 5)
WHERE s.n <= 6600
  AND (CRC32(CONCAT('dm-has-', s.n)) % 100) < 75
  AND (CRC32(CONCAT('dm-hassv-', s.n)) % 100) < 25;

-- Dọn bảng tạm & commit
DROP TEMPORARY TABLE IF EXISTS _seed_staff;
DROP TEMPORARY TABLE IF EXISTS _seed_seq;
COMMIT;
SET autocommit = 1;

-- Thống kê nhanh sau khi seed
SELECT 'chi_nhanh' AS bang, COUNT(*) AS so_ban_ghi FROM chi_nhanh
UNION ALL SELECT 'ban', COUNT(*) FROM ban
UNION ALL SELECT 'mat_hang', COUNT(*) FROM mat_hang
UNION ALL SELECT 'trang_thai_mat_hang_chi_nhanh', COUNT(*) FROM trang_thai_mat_hang_chi_nhanh
UNION ALL SELECT 'nguoi_dung', COUNT(*) FROM nguoi_dung
UNION ALL SELECT 'hoa_don', COUNT(*) FROM hoa_don
UNION ALL SELECT 'chi_tiet_hoa_don', COUNT(*) FROM chi_tiet_hoa_don
UNION ALL SELECT 'dat_lich', COUNT(*) FROM dat_lich
UNION ALL SELECT 'dat_mon', COUNT(*) FROM dat_mon;

SELECT
    MIN(ngay_lap_hoa_don) AS hoa_don_tu_ngay,
    MAX(ngay_lap_hoa_don) AS hoa_don_den_ngay,
    COUNT(*) AS tong_hoa_don,
    SUM(tong_tien) AS tong_doanh_thu_tat_ca
FROM hoa_don;
