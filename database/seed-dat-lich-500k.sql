-- =============================================================================
-- Stress Test Seed Data: +500,000 bản ghi dat_lich (BỔ SUNG, KHÔNG XÓA DỮ LIỆU CŨ)
-- Phù hợp test phân trang, index ngày/chi nhánh/trạng thái, scheduled job.
--
-- Quy mô thêm mới:
--   - dat_lich : +500,000 bản ghi (10 batch x 50,000 dòng, commit từng batch)
--       * 499,000 lịch quá khứ trải đều 4 năm (1,460 ngày) với đỉnh cuối tuần & giờ cao điểm
--       *   1,000 lịch tương lai trong 1..30 ngày tới (55% DA_XAC_NHAN, 38% CHO_XAC_NHAN, 7% DA_HUY)
--   - dat_mon  : ~63,750 dòng món đặt trước gắn với 50,000 lịch đặt mới nhất (Batch 10)
--
-- Điều kiện: DB đã có sẵn bảng và ít nhất 1 chi_nhanh + 1 nguoi_dung (vai_tro = 'KHACH_HANG')
-- (ví dụ đã chạy database/seed.sql hoặc database/seed-perf.sql).
-- =============================================================================

SET NAMES utf8mb4;

-- 1. Nạp danh sách ID thực tế từ DB vào bảng tạm để không phụ thuộc ID cố định
DROP TEMPORARY TABLE IF EXISTS _dl_branches;
CREATE TEMPORARY TABLE _dl_branches (
    idx INT NOT NULL PRIMARY KEY,
    ma_chi_nhanh INT NOT NULL
) ENGINE=InnoDB;

INSERT INTO _dl_branches (idx, ma_chi_nhanh)
SELECT ROW_NUMBER() OVER (ORDER BY ma_chi_nhanh) - 1 AS idx, ma_chi_nhanh
FROM chi_nhanh;

SELECT COUNT(*) INTO @branch_cnt FROM _dl_branches;

DROP TEMPORARY TABLE IF EXISTS _dl_customers;
CREATE TEMPORARY TABLE _dl_customers (
    idx INT NOT NULL PRIMARY KEY,
    ma_khach_hang INT NOT NULL
) ENGINE=InnoDB;

INSERT INTO _dl_customers (idx, ma_khach_hang)
SELECT ROW_NUMBER() OVER (ORDER BY ma_nguoi_dung) - 1 AS idx, ma_nguoi_dung
FROM nguoi_dung
WHERE vai_tro = 'KHACH_HANG';

SELECT COUNT(*) INTO @cust_cnt FROM _dl_customers;

DROP TEMPORARY TABLE IF EXISTS _dl_items;
CREATE TEMPORARY TABLE _dl_items (
    idx INT NOT NULL PRIMARY KEY,
    ma_mat_hang INT NOT NULL,
    gia_mat_hang DECIMAL(12, 2) NOT NULL
) ENGINE=InnoDB;

INSERT INTO _dl_items (idx, ma_mat_hang, gia_mat_hang)
SELECT ROW_NUMBER() OVER (ORDER BY ma_mat_hang) - 1 AS idx, ma_mat_hang, gia_mat_hang
FROM mat_hang;

SELECT COUNT(*) INTO @item_cnt FROM _dl_items;

SELECT COALESCE(MAX(ma_dat_lich), 0) INTO @base_dl_id FROM dat_lich;

-- 2. Bảng chuỗi số tạm 1..50,000 (tái sử dụng cho 10 batch -> tiết kiệm RAM)
DROP TEMPORARY TABLE IF EXISTS _dl_seq50k;
CREATE TEMPORARY TABLE _dl_seq50k (
    n INT NOT NULL PRIMARY KEY
) ENGINE=InnoDB;

INSERT INTO _dl_seq50k (n)
SELECT seq_n
FROM (
    SELECT d4.d * 10000 + d3.d * 1000 + d2.d * 100 + d1.d * 10 + d0.d + 1 AS seq_n
    FROM (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d0
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d1
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d2
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d3
    CROSS JOIN (SELECT 0 AS d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4) d4
) nums;

-- 3. Tối ưu tốc độ bulk insert
SET autocommit = 0;
SET unique_checks = 0;
SET foreign_key_checks = 0;

-- =============================================================================
-- Batch 1 / 10 (50,000 dòng quá khứ: 1 .. 50,000)
-- =============================================================================
SET @batch_off = 0;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 2 / 10 (50,000 dòng quá khứ: 50,001 .. 100,000)
-- =============================================================================
SET @batch_off = 50000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 3 / 10 (50,000 dòng quá khứ: 100,001 .. 150,000)
-- =============================================================================
SET @batch_off = 100000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 4 / 10 (50,000 dòng quá khứ: 150,001 .. 200,000)
-- =============================================================================
SET @batch_off = 150000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 5 / 10 (50,000 dòng quá khứ: 200,001 .. 250,000)
-- =============================================================================
SET @batch_off = 200000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 6 / 10 (50,000 dòng quá khứ: 250,001 .. 300,000)
-- =============================================================================
SET @batch_off = 250000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 7 / 10 (50,000 dòng quá khứ: 300,001 .. 350,000)
-- =============================================================================
SET @batch_off = 300000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 8 / 10 (50,000 dòng quá khứ: 350,001 .. 400,000)
-- =============================================================================
SET @batch_off = 350000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 9 / 10 (50,000 dòng quá khứ: 400,001 .. 450,000)
-- =============================================================================
SET @batch_off = 400000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    CASE
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
        WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
        ELSE 'VANG_MAT'
    END
FROM (
    SELECT
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- Batch 10 / 10 (450,001 .. 499,000 quá khứ + 499,001 .. 500,000 lịch sắp tới 1..30 ngày)
-- =============================================================================
SET @batch_off = 450000;
INSERT INTO dat_lich (ma_dat_lich, ma_khach_hang, ma_chi_nhanh, so_khach, ngay, gio, ghi_chu, trang_thai)
SELECT
    @base_dl_id + x.g,
    c.ma_khach_hang,
    b.ma_chi_nhanh,
    ELT(1 + (CRC32(CONCAT('dl5-g-', x.g)) % 10), 2, 2, 4, 4, 4, 6, 6, 8, 10, 12),
    IF(x.seq_in_batch <= 49000,
        DATE_SUB(CURDATE(), INTERVAL x.final_day DAY),
        DATE_ADD(CURDATE(), INTERVAL (1 + (CRC32(CONCAT('dl5-f-', x.g)) % 30)) DAY)),
    ELT(1 + (CRC32(CONCAT('dl5-t-', x.g)) % 16),
        '11:00:00', '11:30:00', '12:00:00', '12:00:00', '12:30:00', '13:00:00',
        '17:30:00', '18:00:00', '18:00:00', '18:30:00', '18:30:00', '19:00:00',
        '19:00:00', '19:30:00', '20:00:00', '20:30:00'),
    IF((CRC32(CONCAT('dl5-hn-', x.g)) % 100) < 40,
        ELT(1 + (CRC32(CONCAT('dl5-nt-', x.g)) % 10),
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
        NULL),
    IF(x.seq_in_batch <= 49000,
        CASE
            WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 78 THEN 'HOAN_TAT'
            WHEN (CRC32(CONCAT('dl5-st-', x.g)) % 100) < 92 THEN 'DA_HUY'
            ELSE 'VANG_MAT'
        END,
        CASE
            WHEN (CRC32(CONCAT('dl5-fst-', x.g)) % 100) < 55 THEN 'DA_XAC_NHAN'
            WHEN (CRC32(CONCAT('dl5-fst-', x.g)) % 100) < 93 THEN 'CHO_XAC_NHAN'
            ELSE 'DA_HUY'
        END)
FROM (
    SELECT
        s.n AS seq_in_batch,
        @batch_off + s.n AS g,
        LEAST(@branch_cnt - 1, FLOOR(@branch_cnt * POW((CRC32(CONCAT('dl5-b-', @batch_off + s.n)) % 10000) / 10000.0, 1.25))) AS branch_idx,
        LEAST(@cust_cnt - 1, FLOOR(@cust_cnt * POW((CRC32(CONCAT('dl5-c-', @batch_off + s.n)) % 10000) / 10000.0, 1.80))) AS cust_idx,
        CASE
            WHEN DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) DAY)) IN (2, 3, 4, 5)
                 AND (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) >= 4
                 AND (CRC32(CONCAT('dl5-w-', @batch_off + s.n)) % 100) < 25
            THEN GREATEST(1, (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15))) - (1 + (CRC32(CONCAT('dl5-ws-', @batch_off + s.n)) % 3)))
            ELSE (1 + FLOOR(1460 * POW((CRC32(CONCAT('dl5-d-', @batch_off + s.n)) % 10000) / 10000.0, 1.15)))
        END AS final_day
    FROM _dl_seq50k s
    WHERE @branch_cnt > 0 AND @cust_cnt > 0
) x
JOIN _dl_branches b ON b.idx = x.branch_idx
JOIN _dl_customers c ON c.idx = x.cust_idx;
COMMIT;

-- =============================================================================
-- 4. Món đặt trước (dat_mon) cho 50,000 lịch đặt mới nhất (Batch 10: ~63,750 dòng)
-- =============================================================================
-- Pass 1 (~75%): Món #1
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    @base_dl_id + 450000 + s.n AS ma_dat_lich,
    it.ma_mat_hang,
    1 + (CRC32(CONCAT('dm5-q1-', s.n)) % 3) AS so_luong,
    it.gia_mat_hang AS don_gia
FROM _dl_seq50k s
JOIN _dl_items it
    ON it.idx = (CRC32(CONCAT('dm5-i1-', s.n)) % GREATEST(1, @item_cnt))
WHERE @branch_cnt > 0
  AND @cust_cnt > 0
  AND @item_cnt > 0
  AND (CRC32(CONCAT('dm5-has-', s.n)) % 100) < 75;
COMMIT;

-- Pass 2 (~70% của nhóm có đặt món): Món #2 (đảm bảo khác Món #1)
INSERT INTO dat_mon (ma_dat_lich, ma_mat_hang, so_luong, don_gia)
SELECT
    @base_dl_id + 450000 + s.n AS ma_dat_lich,
    it.ma_mat_hang,
    1 + (CRC32(CONCAT('dm5-q2-', s.n)) % 2) AS so_luong,
    it.gia_mat_hang AS don_gia
FROM _dl_seq50k s
JOIN _dl_items it
    ON it.idx = (((CRC32(CONCAT('dm5-i1-', s.n)) % GREATEST(1, @item_cnt)) + 1 + (CRC32(CONCAT('dm5-off-', s.n)) % GREATEST(1, @item_cnt - 1))) % GREATEST(1, @item_cnt))
WHERE @branch_cnt > 0
  AND @cust_cnt > 0
  AND @item_cnt >= 2
  AND (CRC32(CONCAT('dm5-has-', s.n)) % 100) < 75
  AND (CRC32(CONCAT('dm5-has2-', s.n)) % 100) < 70;
COMMIT;

-- 5. Khôi phục cấu hình phiên, dọn bảng tạm & kiểm tra kết quả
SET foreign_key_checks = 1;
SET unique_checks = 1;
SET autocommit = 1;

DROP TEMPORARY TABLE IF EXISTS _dl_seq50k;
DROP TEMPORARY TABLE IF EXISTS _dl_items;
DROP TEMPORARY TABLE IF EXISTS _dl_customers;
DROP TEMPORARY TABLE IF EXISTS _dl_branches;

SELECT
    COUNT(*) AS tong_dat_lich,
    MIN(ngay) AS tu_ngay,
    MAX(ngay) AS den_ngay
FROM dat_lich;

SELECT trang_thai, COUNT(*) AS so_luong
FROM dat_lich
GROUP BY trang_thai
ORDER BY so_luong DESC;

SELECT COUNT(*) AS tong_dat_mon FROM dat_mon;
