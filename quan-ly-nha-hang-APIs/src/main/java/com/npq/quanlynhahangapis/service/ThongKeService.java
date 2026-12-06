package com.npq.quanlynhahangapis.service;

import com.npq.quanlynhahangapis.dto.response.DoanhThuTheoChiNhanhResponse;
import com.npq.quanlynhahangapis.dto.response.DoanhThuTheoNgayResponse;
import com.npq.quanlynhahangapis.dto.response.DoanhThuTheoNguonResponse;
import com.npq.quanlynhahangapis.dto.response.ThongKeTongQuanTrongNgayResponse;
import com.npq.quanlynhahangapis.entity.*;
import com.npq.quanlynhahangapis.entity.enums.*;
import com.npq.quanlynhahangapis.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;

@Service
@RequiredArgsConstructor
public class ThongKeService {
    private final HoaDonService hoaDonService;
    private final HoaDonRepository hoaDonRepository;
    private final DatLichRepository datLichRepository;
    private final BanRepository banRepository;
    private final ChiNhanhRepository chiNhanhRepository;
    private final NguoiDungRepository nguoiDungRepository;
    private final MatHangRepository matHangRepository;
    private final TrangThaiMatHangChiNhanhRepository trangThaiMatHangChiNhanhRepository;

    public ThongKeTongQuanTrongNgayResponse layTongQuanHomNay(Integer maChiNhanh, LocalDate ngay) {
        if (ngay == null) ngay = LocalDate.now();
        BigDecimal rawTong = hoaDonService.tongDoanhThuTrongNgay(maChiNhanh, ngay);
        BigDecimal tong = rawTong != null ? rawTong : BigDecimal.ZERO;
        Integer soHoaDonHoanThanh = hoaDonService.soHoaDonBanTrongNgay(maChiNhanh, ngay);
        Integer soHoaDonDaHuy = hoaDonService.soHoaDonDaHuyTrongNgay(maChiNhanh, ngay);
        BigDecimal trungBinhHoaDon = hoaDonService.trungBinhTrenHoaDon(maChiNhanh, ngay);

        return ThongKeTongQuanTrongNgayResponse.builder()
                .tong(tong)
                .soHoaDonHoanThanh(soHoaDonHoanThanh)
                .soHoaDonDaHuy(soHoaDonDaHuy)
                .trungBinhHoaDon(trungBinhHoaDon)
                .build();
    }

    public List<DoanhThuTheoNgayResponse> layDoanhThuTheoNgay(Integer maChiNhanh, LocalDate tuNgay, LocalDate denNgay) {
        return hoaDonService.layDoanhThuTuNgay_DenNgay(maChiNhanh, tuNgay, denNgay);
    }

    @Transactional(readOnly = true)
    public List<DoanhThuTheoChiNhanhResponse> layDoanhThuTheoChiNhanh(LocalDate tuNgay, LocalDate denNgay) {
        LocalDate end = denNgay != null ? denNgay : LocalDate.now();
        LocalDate start = tuNgay != null ? tuNgay : end.minusDays(29);

        List<ChiNhanh> branches = chiNhanhRepository.findAll();
        List<HoaDon> completed = hoaDonRepository.findAll().stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH)
                .filter(hd -> isWithinDateRange(hd.getNgayLapHoaDon() != null ? hd.getNgayLapHoaDon().toLocalDate() : null, start, end))
                .toList();

        return branches.stream()
                .map(cn -> {
                    BigDecimal rev = completed.stream()
                            .filter(hd -> hd.getBan() != null && hd.getBan().getChiNhanh() != null
                                    && Objects.equals(hd.getBan().getChiNhanh().getMaChiNhanh(), cn.getMaChiNhanh()))
                            .map(hd -> safeBigDecimal(hd.getTongTien()))
                            .reduce(BigDecimal.ZERO, BigDecimal::add);
                    return DoanhThuTheoChiNhanhResponse.builder()
                            .branch(cn.getTenChiNhanh())
                            .revenue(rev)
                            .build();
                })
                .toList();
    }

    @Transactional(readOnly = true)
    public List<DoanhThuTheoNguonResponse> layDoanhThuTheoNguon(Integer maChiNhanh, LocalDate tuNgay, LocalDate denNgay) {
        LocalDate end = denNgay != null ? denNgay : LocalDate.now();
        LocalDate start = tuNgay != null ? tuNgay : end.minusDays(29);

        List<HoaDon> completed = hoaDonRepository.findAll().stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH)
                .filter(hd -> matchesBranch(hd, maChiNhanh))
                .filter(hd -> isWithinDateRange(hd.getNgayLapHoaDon() != null ? hd.getNgayLapHoaDon().toLocalDate() : null, start, end))
                .toList();

        return List.of(
                buildNguonResponse(completed, Nguon.DAT_LICH, "Đặt lịch trước"),
                buildNguonResponse(completed, Nguon.VANG_LAI, "Khách vãng lai")
        );
    }

    private DoanhThuTheoNguonResponse buildNguonResponse(List<HoaDon> invoices, Nguon nguon, String label) {
        BigDecimal total = invoices.stream()
                .filter(hd -> hd.getNguon() == nguon)
                .map(hd -> safeBigDecimal(hd.getTongTien()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return DoanhThuTheoNguonResponse.builder()
                .name(nguon.name())
                .label(label)
                .value(total)
                .build();
    }

    @Transactional(readOnly = true)
    public Map<String, Object> layDashboardTongHop(Integer maChiNhanh, LocalDate tuNgay, LocalDate denNgay) {
        LocalDate rawEnd = denNgay != null ? denNgay : LocalDate.now();
        LocalDate rawStart = tuNgay != null ? tuNgay : rawEnd.minusDays(6);
        final LocalDate start = rawStart.isAfter(rawEnd) ? rawEnd : rawStart;
        final LocalDate end = rawStart.isAfter(rawEnd) ? rawStart : rawEnd;

        long days = ChronoUnit.DAYS.between(start, end) + 1;
        LocalDate prevEnd = start.minusDays(1);
        LocalDate prevStart = prevEnd.minusDays(days - 1);
        LocalDate today = LocalDate.now();

        List<HoaDon> allInvoices = hoaDonRepository.findAll();
        List<HoaDon> branchInvoices = allInvoices.stream()
                .filter(hd -> matchesBranch(hd, maChiNhanh))
                .toList();

        List<HoaDon> periodInvoices = branchInvoices.stream()
                .filter(hd -> hd.getNgayLapHoaDon() != null
                        && isWithinDateRange(hd.getNgayLapHoaDon().toLocalDate(), start, end))
                .toList();

        List<HoaDon> completedPeriodInvoices = periodInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH)
                .toList();

        BigDecimal tongDoanhThu = completedPeriodInvoices.stream()
                .map(hd -> safeBigDecimal(hd.getTongTien()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        BigDecimal doanhThuHomNay = branchInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH
                        && hd.getNgayLapHoaDon() != null
                        && hd.getNgayLapHoaDon().toLocalDate().equals(today))
                .map(hd -> safeBigDecimal(hd.getTongTien()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        BigDecimal doanhThuKyTruoc = branchInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH
                        && hd.getNgayLapHoaDon() != null
                        && isWithinDateRange(hd.getNgayLapHoaDon().toLocalDate(), prevStart, prevEnd))
                .map(hd -> safeBigDecimal(hd.getTongTien()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        double tangTruongPct = 0.0;
        if (doanhThuKyTruoc.compareTo(BigDecimal.ZERO) > 0) {
            tangTruongPct = tongDoanhThu.subtract(doanhThuKyTruoc)
                    .multiply(BigDecimal.valueOf(100))
                    .divide(doanhThuKyTruoc, 1, RoundingMode.HALF_UP)
                    .doubleValue();
        } else if (tongDoanhThu.compareTo(BigDecimal.ZERO) > 0) {
            tangTruongPct = 100.0;
        }

        long hoaDonHoanThanh = completedPeriodInvoices.size();
        long hoaDonDangPhucVu = periodInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.DANG_PHUC_VU || hd.getTrangThai() == TrangThaiHoaDon.DANG_XU_LY)
                .count();
        long hoaDonDaHuy = periodInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.DA_HUY)
                .count();

        BigDecimal giaTriTrungBinhDon = hoaDonHoanThanh > 0
                ? tongDoanhThu.divide(BigDecimal.valueOf(hoaDonHoanThanh), 0, RoundingMode.HALF_UP)
                : BigDecimal.ZERO;

        List<DatLich> branchBookings = datLichRepository.findAll().stream()
                .filter(dl -> maChiNhanh == null || (dl.getChiNhanh() != null && Objects.equals(dl.getChiNhanh().getMaChiNhanh(), maChiNhanh)))
                .toList();

        List<DatLich> periodBookings = branchBookings.stream()
                .filter(dl -> isWithinDateRange(dl.getNgay(), start, end))
                .toList();

        long datLichChoXacNhan = branchBookings.stream().filter(dl -> dl.getTrangThai() == TrangThaiDatLich.CHO_XAC_NHAN).count();
        long datLichDaXacNhan = branchBookings.stream().filter(dl -> dl.getTrangThai() == TrangThaiDatLich.DA_XAC_NHAN).count();
        long datLichDangPhucVu = branchBookings.stream().filter(dl -> dl.getTrangThai() == TrangThaiDatLich.DANG_PHUC_VU).count();
        long datLichHoanTat = periodBookings.stream().filter(dl -> dl.getTrangThai() == TrangThaiDatLich.HOAN_TAT).count();
        long datLichDaHuy = periodBookings.stream().filter(dl -> dl.getTrangThai() == TrangThaiDatLich.DA_HUY || dl.getTrangThai() == TrangThaiDatLich.VANG_MAT).count();

        List<Ban> tables = maChiNhanh != null
                ? banRepository.findByChiNhanh_MaChiNhanh(maChiNhanh)
                : banRepository.findAll();
        long tongBan = tables.size();
        long banTrong = tables.stream().filter(b -> Boolean.TRUE.equals(b.getTrangThai())).count();
        long banDangPhucVu = tongBan - banTrong;
        double tyLeLapDayBanPct = tongBan > 0
                ? BigDecimal.valueOf(banDangPhucVu * 100.0 / tongBan).setScale(1, RoundingMode.HALF_UP).doubleValue()
                : 0.0;

        List<NguoiDung> users = nguoiDungRepository.findAll();
        long tongKhachHang = users.stream().filter(u -> u.getVaiTro() == VaiTro.KHACH_HANG).count();
        long tongNhanVien = users.stream().filter(u -> u.getVaiTro() == VaiTro.ADMIN || u.getVaiTro() == VaiTro.QUAN_LY).count();

        List<ChiNhanh> allBranches = chiNhanhRepository.findAll();
        long tongChiNhanhHoatDong = allBranches.stream().filter(ChiNhanh::isTrangThai).count();
        long tongMatHang = matHangRepository.count();

        Map<String, Object> kpis = new LinkedHashMap<>();
        kpis.put("tongDoanhThu", tongDoanhThu);
        kpis.put("doanhThuHomNay", doanhThuHomNay);
        kpis.put("doanhThuKyTruoc", doanhThuKyTruoc);
        kpis.put("tangTruongDoanhThuPct", tangTruongPct);
        kpis.put("tongHoaDon", periodInvoices.size());
        kpis.put("hoaDonHoanThanh", hoaDonHoanThanh);
        kpis.put("hoaDonDangPhucVu", hoaDonDangPhucVu);
        kpis.put("hoaDonDaHuy", hoaDonDaHuy);
        kpis.put("giaTriTrungBinhDon", giaTriTrungBinhDon);
        kpis.put("tongDatLich", periodBookings.size());
        kpis.put("datLichChoXacNhan", datLichChoXacNhan);
        kpis.put("datLichDaXacNhan", datLichDaXacNhan);
        kpis.put("datLichDangPhucVu", datLichDangPhucVu);
        kpis.put("datLichHoanTat", datLichHoanTat);
        kpis.put("datLichDaHuy", datLichDaHuy);
        kpis.put("tongBan", tongBan);
        kpis.put("banDangPhucVu", banDangPhucVu);
        kpis.put("banTrong", banTrong);
        kpis.put("tyLeLapDayBanPct", tyLeLapDayBanPct);
        kpis.put("tongKhachHang", tongKhachHang);
        kpis.put("tongNhanVien", tongNhanVien);
        kpis.put("tongChiNhanhHoatDong", tongChiNhanhHoatDong);
        kpis.put("tongMatHang", tongMatHang);

        // Daily revenue (zero-filled across [start..end])
        Map<LocalDate, BigDecimal> revByDay = new LinkedHashMap<>();
        Map<LocalDate, Long> countByDay = new LinkedHashMap<>();
        for (LocalDate d = start; !d.isAfter(end); d = d.plusDays(1)) {
            revByDay.put(d, BigDecimal.ZERO);
            countByDay.put(d, 0L);
        }
        for (HoaDon hd : completedPeriodInvoices) {
            LocalDate d = hd.getNgayLapHoaDon().toLocalDate();
            revByDay.computeIfPresent(d, (k, v) -> v.add(safeBigDecimal(hd.getTongTien())));
            countByDay.computeIfPresent(d, (k, v) -> v + 1);
        }
        List<Map<String, Object>> doanhThuTheoNgay = new ArrayList<>();
        for (LocalDate d : revByDay.keySet()) {
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("ngay", d.toString());
            row.put("doanhThu", revByDay.get(d));
            row.put("soHoaDon", countByDay.get(d));
            doanhThuTheoNgay.add(row);
        }

        // Branch breakdown (all completed invoices in period across branches)
        List<HoaDon> allCompletedPeriod = allInvoices.stream()
                .filter(hd -> hd.getTrangThai() == TrangThaiHoaDon.HOAN_THANH
                        && hd.getNgayLapHoaDon() != null
                        && isWithinDateRange(hd.getNgayLapHoaDon().toLocalDate(), start, end))
                .toList();
        List<Ban> allTables = banRepository.findAll();
        List<Map<String, Object>> doanhThuTheoChiNhanh = new ArrayList<>();
        for (ChiNhanh cn : allBranches) {
            if (maChiNhanh != null && !Objects.equals(cn.getMaChiNhanh(), maChiNhanh)) {
                continue;
            }
            List<HoaDon> cnInv = allCompletedPeriod.stream()
                    .filter(hd -> hd.getBan() != null && hd.getBan().getChiNhanh() != null
                            && Objects.equals(hd.getBan().getChiNhanh().getMaChiNhanh(), cn.getMaChiNhanh()))
                    .toList();
            BigDecimal cnRev = cnInv.stream()
                    .map(hd -> safeBigDecimal(hd.getTongTien()))
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
            List<Ban> cnTables = allTables.stream()
                    .filter(b -> b.getChiNhanh() != null && Objects.equals(b.getChiNhanh().getMaChiNhanh(), cn.getMaChiNhanh()))
                    .toList();
            long cnBusy = cnTables.stream().filter(b -> !Boolean.TRUE.equals(b.getTrangThai())).count();

            Map<String, Object> row = new LinkedHashMap<>();
            row.put("maChiNhanh", cn.getMaChiNhanh());
            row.put("tenChiNhanh", cn.getTenChiNhanh());
            row.put("doanhThu", cnRev);
            row.put("soHoaDon", cnInv.size());
            row.put("tongBan", cnTables.size());
            row.put("banDangPhucVu", cnBusy);
            doanhThuTheoChiNhanh.add(row);
        }

        // Revenue by source
        List<Map<String, Object>> doanhThuTheoNguon = List.of(
                buildNguonMap(completedPeriodInvoices, Nguon.DAT_LICH, "Đặt lịch trước"),
                buildNguonMap(completedPeriodInvoices, Nguon.VANG_LAI, "Khách vãng lai")
        );

        // Top selling items & category breakdown
        Map<Integer, ItemStats> itemStatsMap = new LinkedHashMap<>();
        Map<LoaiMatHang, CategoryStats> catStatsMap = new EnumMap<>(LoaiMatHang.class);
        for (LoaiMatHang l : LoaiMatHang.values()) {
            catStatsMap.put(l, new CategoryStats());
        }
        for (HoaDon hd : completedPeriodInvoices) {
            if (hd.getListChiTietHoaDon() == null) continue;
            for (ChiTietHoaDon ct : hd.getListChiTietHoaDon()) {
                MatHang mh = ct.getMatHang();
                if (mh == null) continue;
                int qty = ct.getSoLuong() != null ? ct.getSoLuong() : 0;
                BigDecimal lineTotal = safeBigDecimal(ct.getDonGia()).multiply(BigDecimal.valueOf(qty));

                ItemStats st = itemStatsMap.computeIfAbsent(mh.getMaMatHang(), k -> new ItemStats(mh));
                st.qty += qty;
                st.revenue = st.revenue.add(lineTotal);

                if (mh.getLoaiMatHang() != null) {
                    CategoryStats cs = catStatsMap.get(mh.getLoaiMatHang());
                    cs.qty += qty;
                    cs.revenue = cs.revenue.add(lineTotal);
                }
            }
        }

        List<Map<String, Object>> topMatHang = itemStatsMap.values().stream()
                .sorted(Comparator.comparing((ItemStats s) -> s.revenue).reversed())
                .limit(8)
                .map(s -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("maMatHang", s.matHang.getMaMatHang());
                    m.put("tenMatHang", s.matHang.getTenMatHang());
                    m.put("loaiMatHang", s.matHang.getLoaiMatHang() != null ? s.matHang.getLoaiMatHang().name() : null);
                    m.put("anhMinhHoa", s.matHang.getAnhMinhHoa());
                    m.put("soLuongBan", s.qty);
                    m.put("doanhThu", s.revenue);
                    return m;
                })
                .toList();

        List<Map<String, Object>> doanhThuTheoLoaiMatHang = List.of(
                buildCategoryMap(LoaiMatHang.MON_AN, "Món ăn", catStatsMap.get(LoaiMatHang.MON_AN)),
                buildCategoryMap(LoaiMatHang.THUC_UONG, "Thức uống", catStatsMap.get(LoaiMatHang.THUC_UONG)),
                buildCategoryMap(LoaiMatHang.DICH_VU, "Dịch vụ", catStatsMap.get(LoaiMatHang.DICH_VU))
        );

        // Peak booking hours
        Map<Integer, HourStats> hourMap = new TreeMap<>();
        for (DatLich dl : branchBookings) {
            if (dl.getGio() == null || dl.getTrangThai() == TrangThaiDatLich.DA_HUY) continue;
            int hour = dl.getGio().getHour();
            HourStats hs = hourMap.computeIfAbsent(hour, k -> new HourStats());
            hs.bookings += 1;
            hs.guests += (dl.getSoKhach() != null ? dl.getSoKhach() : 0);
        }
        List<Map<String, Object>> datLichTheoKhungGio = hourMap.entrySet().stream()
                .map(e -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("khungGio", String.format("%02d:00", e.getKey()));
                    m.put("soLuotDat", e.getValue().bookings);
                    m.put("tongKhach", e.getValue().guests);
                    return m;
                })
                .toList();

        // Booking status distribution
        List<Map<String, Object>> trangThaiDatLich = List.of(
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.CHO_XAC_NHAN, "Chờ xác nhận"),
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.DA_XAC_NHAN, "Đã xác nhận"),
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.DANG_PHUC_VU, "Đang phục vụ"),
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.HOAN_TAT, "Hoàn tất"),
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.DA_HUY, "Đã hủy"),
                buildBookingStatusMap(branchBookings, TrangThaiDatLich.VANG_MAT, "Vắng mặt")
        );

        // Recent invoices (top 8 latest across branch filter)
        List<Map<String, Object>> hoaDonGanDay = branchInvoices.stream()
                .sorted(Comparator.comparing(HoaDon::getNgayLapHoaDon, Comparator.nullsLast(Comparator.reverseOrder())))
                .limit(8)
                .map(hd -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("maHoaDon", hd.getMaHoaDon());
                    m.put("maBan", hd.getBan() != null ? hd.getBan().getMaBan() : null);
                    m.put("maChiNhanh", hd.getBan() != null && hd.getBan().getChiNhanh() != null ? hd.getBan().getChiNhanh().getMaChiNhanh() : null);
                    m.put("tenChiNhanh", hd.getBan() != null && hd.getBan().getChiNhanh() != null ? hd.getBan().getChiNhanh().getTenChiNhanh() : "—");
                    m.put("nguon", hd.getNguon() != null ? hd.getNguon().name() : null);
                    m.put("trangThai", hd.getTrangThai() != null ? hd.getTrangThai().name() : null);
                    m.put("tongTien", safeBigDecimal(hd.getTongTien()));
                    m.put("ngayLapHoaDon", hd.getNgayLapHoaDon());
                    m.put("tenKhachHang", formatUserName(hd.getKhachHang(), "Khách vãng lai"));
                    return m;
                })
                .toList();

        // Upcoming / active bookings (top 8)
        List<Map<String, Object>> datLichSapToi = branchBookings.stream()
                .filter(dl -> dl.getTrangThai() == TrangThaiDatLich.CHO_XAC_NHAN
                        || dl.getTrangThai() == TrangThaiDatLich.DA_XAC_NHAN
                        || dl.getTrangThai() == TrangThaiDatLich.DANG_PHUC_VU)
                .sorted(Comparator.comparing(DatLich::getNgay, Comparator.nullsLast(Comparator.naturalOrder()))
                        .thenComparing(DatLich::getGio, Comparator.nullsLast(Comparator.naturalOrder())))
                .limit(8)
                .map(dl -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("maDatLich", dl.getMaDatLich());
                    m.put("tenKhachHang", formatUserName(dl.getNguoiDung(), "Khách hàng"));
                    m.put("soDienThoai", dl.getNguoiDung() != null ? dl.getNguoiDung().getSoDienThoai() : "");
                    m.put("tenChiNhanh", dl.getChiNhanh() != null ? dl.getChiNhanh().getTenChiNhanh() : "—");
                    m.put("ngay", dl.getNgay());
                    m.put("gio", dl.getGio());
                    m.put("soKhach", dl.getSoKhach());
                    m.put("trangThai", dl.getTrangThai() != null ? dl.getTrangThai().name() : null);
                    return m;
                })
                .toList();

        // Menu alerts (HET_HANG or NGUNG_BAN)
        List<Map<String, Object>> canhBaoThucDon = trangThaiMatHangChiNhanhRepository.findAll().stream()
                .filter(tt -> tt.getTrangThaiMatHang() != TrangThaiMatHang.DANG_BAN)
                .filter(tt -> maChiNhanh == null || (tt.getChiNhanh() != null && Objects.equals(tt.getChiNhanh().getMaChiNhanh(), maChiNhanh)))
                .map(tt -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("maChiNhanh", tt.getChiNhanh() != null ? tt.getChiNhanh().getMaChiNhanh() : null);
                    m.put("tenChiNhanh", tt.getChiNhanh() != null ? tt.getChiNhanh().getTenChiNhanh() : "—");
                    m.put("maMatHang", tt.getMatHang() != null ? tt.getMatHang().getMaMatHang() : null);
                    m.put("tenMatHang", tt.getMatHang() != null ? tt.getMatHang().getTenMatHang() : "—");
                    m.put("trangThaiMatHang", tt.getTrangThaiMatHang().name());
                    return m;
                })
                .toList();

        Map<String, Object> filter = new LinkedHashMap<>();
        filter.put("maChiNhanh", maChiNhanh);
        filter.put("tuNgay", start.toString());
        filter.put("denNgay", end.toString());

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("filter", filter);
        result.put("kpis", kpis);
        result.put("doanhThuTheoNgay", doanhThuTheoNgay);
        result.put("doanhThuTheoChiNhanh", doanhThuTheoChiNhanh);
        result.put("doanhThuTheoNguon", doanhThuTheoNguon);
        result.put("topMatHang", topMatHang);
        result.put("doanhThuTheoLoaiMatHang", doanhThuTheoLoaiMatHang);
        result.put("datLichTheoKhungGio", datLichTheoKhungGio);
        result.put("trangThaiDatLich", trangThaiDatLich);
        result.put("hoaDonGanDay", hoaDonGanDay);
        result.put("datLichSapToi", datLichSapToi);
        result.put("canhBaoThucDon", canhBaoThucDon);
        return result;
    }

    private Map<String, Object> buildNguonMap(List<HoaDon> invoices, Nguon nguon, String label) {
        List<HoaDon> filtered = invoices.stream().filter(hd -> hd.getNguon() == nguon).toList();
        BigDecimal total = filtered.stream().map(hd -> safeBigDecimal(hd.getTongTien())).reduce(BigDecimal.ZERO, BigDecimal::add);
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("nguon", nguon.name());
        m.put("label", label);
        m.put("doanhThu", total);
        m.put("soHoaDon", filtered.size());
        return m;
    }

    private Map<String, Object> buildCategoryMap(LoaiMatHang loai, String label, CategoryStats stats) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("loai", loai.name());
        m.put("label", label);
        m.put("doanhThu", stats != null ? stats.revenue : BigDecimal.ZERO);
        m.put("soLuong", stats != null ? stats.qty : 0);
        return m;
    }

    private Map<String, Object> buildBookingStatusMap(List<DatLich> bookings, TrangThaiDatLich st, String label) {
        long count = bookings.stream().filter(dl -> dl.getTrangThai() == st).count();
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("trangThai", st.name());
        m.put("label", label);
        m.put("soLuong", count);
        return m;
    }

    private boolean matchesBranch(HoaDon hd, Integer maChiNhanh) {
        if (maChiNhanh == null) return true;
        return hd.getBan() != null && hd.getBan().getChiNhanh() != null
                && Objects.equals(hd.getBan().getChiNhanh().getMaChiNhanh(), maChiNhanh);
    }

    private boolean isWithinDateRange(LocalDate date, LocalDate start, LocalDate end) {
        if (date == null) return false;
        return !date.isBefore(start) && !date.isAfter(end);
    }

    private BigDecimal safeBigDecimal(BigDecimal value) {
        return value != null ? value : BigDecimal.ZERO;
    }

    private String formatUserName(NguoiDung u, String fallback) {
        if (u == null) return fallback;
        String ho = u.getHo() != null ? u.getHo().trim() : "";
        String ten = u.getTen() != null ? u.getTen().trim() : "";
        String full = (ho + " " + ten).trim();
        if (!full.isEmpty()) return full;
        return u.getTaiKhoan() != null ? u.getTaiKhoan() : fallback;
    }

    private static class ItemStats {
        final MatHang matHang;
        int qty = 0;
        BigDecimal revenue = BigDecimal.ZERO;

        ItemStats(MatHang matHang) {
            this.matHang = matHang;
        }
    }

    private static class CategoryStats {
        int qty = 0;
        BigDecimal revenue = BigDecimal.ZERO;
    }

    private static class HourStats {
        long bookings = 0;
        long guests = 0;
    }
}
