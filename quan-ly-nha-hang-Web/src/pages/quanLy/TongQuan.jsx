import { useState, useEffect, useMemo } from "react";
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  BarChart,
  Bar,
  PieChart,
  Pie,
  Cell,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
} from "recharts";
import {
  TrendingUp,
  TrendingDown,
  Building2,
  FileText,
  DollarSign,
  CalendarClock,
  Armchair,
  RefreshCw,
  Download,
  Plus,
  ShieldCheck,
  AlertTriangle,
  Award,
  Clock,
  Users,
  Utensils,
} from "lucide-react";
import { layDashboardTongHop } from "../../services/dashboard.service";
import {
  dinhDangTien,
  dinhDangTienRutGon,
  dinhDangNgay,
  dinhDangNgayGio,
} from "../../utils/dinhDang";
import { useAuth } from "../../contexts/AuthContext";

function toIsoDate(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, "0");
  const d = String(date.getDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

function getPresetRange(preset) {
  const end = new Date();
  const start = new Date(end);
  if (preset === "1d") {
    return { tuNgay: toIsoDate(end), denNgay: toIsoDate(end) };
  }
  if (preset === "30d") {
    start.setDate(end.getDate() - 29);
    return { tuNgay: toIsoDate(start), denNgay: toIsoDate(end) };
  }
  if (preset === "month") {
    const first = new Date(end.getFullYear(), end.getMonth(), 1);
    return { tuNgay: toIsoDate(first), denNgay: toIsoDate(end) };
  }
  start.setDate(end.getDate() - 6);
  return { tuNgay: toIsoDate(start), denNgay: toIsoDate(end) };
}

const CHART_COLORS = ["#D4962B", "#2563EB", "#10B981", "#8B5CF6", "#F59E0B"];

const tooltipStyle = {
  backgroundColor: "#18110a",
  border: "1px solid rgba(212,150,43,0.35)",
  borderRadius: "10px",
  fontSize: "12px",
  color: "#fef3c7",
  boxShadow: "0 10px 25px rgba(0,0,0,0.45)",
  padding: "8px 12px",
};

const INVOICE_STATUS_META = {
  HOAN_THANH: { bg: "var(--success-bg)", text: "var(--success)", label: "Hoàn thành" },
  DANG_PHUC_VU: { bg: "#FFFBEB", text: "#D97706", label: "Đang phục vụ" },
  DANG_XU_LY: { bg: "var(--info-bg)", text: "var(--info)", label: "Đang xử lý" },
  DA_HUY: { bg: "var(--danger-bg)", text: "var(--danger)", label: "Đã hủy" },
};

const BOOKING_STATUS_META = {
  CHO_XAC_NHAN: { bg: "#EFF6FF", text: "#2563EB", label: "Chờ xác nhận" },
  DA_XAC_NHAN: { bg: "#ECFDF5", text: "#059669", label: "Đã xác nhận" },
  DANG_PHUC_VU: { bg: "#FFFBEB", text: "#D97706", label: "Đang phục vụ" },
  HOAN_TAT: { bg: "#F0FDF4", text: "#16A34A", label: "Hoàn tất" },
  DA_HUY: { bg: "#FEF2F2", text: "#DC2626", label: "Đã hủy" },
  VANG_MAT: { bg: "#F3F4F6", text: "#6B7280", label: "Vắng mặt" },
};

const ITEM_TYPE_LABEL = {
  MON_AN: "Món ăn",
  THUC_UONG: "Thức uống",
  DICH_VU: "Dịch vụ",
};

function KpiCard({ label, value, sub, icon: Icon, color, badge }) {
  return (
    <div
      className="bg-white rounded-xl p-4 border flex flex-col justify-between gap-2"
      style={{ borderColor: "var(--border)" }}
    >
      <div className="flex items-start justify-between gap-2">
        <div
          className="text-xs font-medium"
          style={{ color: "var(--muted-foreground)" }}
        >
          {label}
        </div>
        <div
          className="w-8 h-8 rounded-lg flex items-center justify-center shrink-0"
          style={{ background: `${color}18` }}
        >
          <Icon size={15} style={{ color }} />
        </div>
      </div>
      <div
        className="text-xl font-bold leading-tight"
        style={{ color: "var(--foreground)" }}
      >
        {value}
      </div>
      <div className="flex items-center justify-between gap-2 min-h-[18px]">
        {sub && (
          <span
            className="text-[11px] truncate"
            style={{ color: "var(--muted-foreground)" }}
          >
            {sub}
          </span>
        )}
        {badge}
      </div>
    </div>
  );
}

function Dashboard({
  onNavigate,
  onSelectInvoice,
  chi_nhanh = [],
  selectedBranchId,
  isPos,
}) {
  const { nguoiDung, hasPermission } = useAuth();
  const isAdmin = nguoiDung?.vaiTro === "ADMIN" && !isPos;

  const [preset, setPreset] = useState("7d");
  const [dateRange, setDateRange] = useState(() => getPresetRange("7d"));
  const [branchFilter, setBranchFilter] = useState(() =>
    isAdmin ? "ALL" : String(selectedBranchId || ""),
  );
  const [chartMetric, setChartMetric] = useState("doanhThu");
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [reloadTick, setReloadTick] = useState(0);

  const effectiveBranchId =
    branchFilter === "ALL"
      ? undefined
      : branchFilter || (isPos ? selectedBranchId : undefined);

  useEffect(() => {
    let cancelled = false;
    layDashboardTongHop({
      maChiNhanh: effectiveBranchId,
      tuNgay: dateRange.tuNgay,
      denNgay: dateRange.denNgay,
    })
      .then((res) => {
        if (!cancelled) {
          setError(null);
          setData(res);
        }
      })
      .catch((err) => {
        if (!cancelled) {
          setError(
            err.response?.data?.message ||
              "Không thể tải dữ liệu thống kê tổng quan!",
          );
        }
      })
      .finally(() => {
        if (!cancelled) {
          setLoading(false);
        }
      });
    return () => {
      cancelled = true;
    };
  }, [effectiveBranchId, dateRange.tuNgay, dateRange.denNgay, reloadTick]);

  const kpis = data?.kpis || {};
  const dailySeries = useMemo(
    () =>
      (data?.doanhThuTheoNgay || []).map((row) => ({
        ...row,
        ngayLabel: row.ngay ? row.ngay.slice(5).split("-").reverse().join("/") : "",
        doanhThuNum: Number(row.doanhThu || 0),
        soHoaDonNum: Number(row.soHoaDon || 0),
      })),
    [data],
  );

  const branchSeries = useMemo(
    () =>
      (data?.doanhThuTheoChiNhanh || []).map((b) => ({
        ...b,
        shortName: b.tenChiNhanh?.replace("L'Délice – ", "") || `CN #${b.maChiNhanh}`,
        doanhThuNum: Number(b.doanhThu || 0),
      })),
    [data],
  );

  const sourceSeries = useMemo(
    () =>
      (data?.doanhThuTheoNguon || []).map((s) => ({
        ...s,
        valueNum: Number(s.doanhThu || 0),
      })),
    [data],
  );

  const categorySeries = useMemo(
    () =>
      (data?.doanhThuTheoLoaiMatHang || []).map((c) => ({
        ...c,
        valueNum: Number(c.doanhThu || 0),
      })),
    [data],
  );

  const peakHours = data?.datLichTheoKhungGio || [];
  const topItems = data?.topMatHang || [];
  const bookingStatuses = data?.trangThaiDatLich || [];
  const recentInvoices = data?.hoaDonGanDay || [];
  const upcomingBookings = data?.datLichSapToi || [];
  const menuAlerts = data?.canhBaoThucDon || [];

  const handlePresetClick = (nextPreset) => {
    setLoading(true);
    setPreset(nextPreset);
    setDateRange(getPresetRange(nextPreset));
  };

  const handleExportCsv = () => {
    const lines = [
      ["Bao cao tong quan L'DELICE", `${dateRange.tuNgay} -> ${dateRange.denNgay}`],
      [],
      ["Chi so KPI", "Gia tri"],
      ["Tong doanh thu", kpis.tongDoanhThu || 0],
      ["Doanh thu hom nay", kpis.doanhThuHomNay || 0],
      ["Tang truong vs ky truoc (%)", kpis.tangTruongDoanhThuPct ?? 0],
      ["Hoa don hoan thanh", kpis.hoaDonHoanThanh || 0],
      ["Gia tri trung binh don", kpis.giaTriTrungBinhDon || 0],
      ["Ty le lap day ban (%)", kpis.tyLeLapDayBanPct ?? 0],
      [],
      ["Doanh thu theo ngay", "Doanh thu (VND)", "So hoa don"],
      ...dailySeries.map((r) => [r.ngay, r.doanhThuNum, r.soHoaDonNum]),
      [],
      ["Chi nhanh", "Doanh thu (VND)", "So hoa don", "Ban dang phuc vu / Tong"],
      ...branchSeries.map((b) => [
        b.tenChiNhanh,
        b.doanhThuNum,
        b.soHoaDon,
        `${b.banDangPhucVu}/${b.tongBan}`,
      ]),
      [],
      ["Top mat hang", "Loai", "So luong ban", "Doanh thu (VND)"],
      ...topItems.map((m) => [
        m.tenMatHang,
        ITEM_TYPE_LABEL[m.loaiMatHang] || m.loaiMatHang,
        m.soLuongBan,
        m.doanhThu,
      ]),
    ];

    const csv =
      "\uFEFF" +
      lines
        .map((row) =>
          row
            .map((cell) => `"${String(cell ?? "").replace(/"/g, '""')}"`)
            .join(","),
        )
        .join("\r\n");

    const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `bao-cao-ldelice-${dateRange.tuNgay}_${dateRange.denNgay}.csv`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const growthPct = Number(kpis.tangTruongDoanhThuPct || 0);
  const growthPositive = growthPct >= 0;

  return (
    <div className="p-5 flex flex-col gap-5 max-w-[1440px] mx-auto">
      {/* Toolbar: Filters & Quick Actions */}
      <div
        className="bg-white rounded-xl border p-4 flex flex-wrap items-center justify-between gap-3"
        style={{ borderColor: "var(--border)" }}
      >
        <div className="flex flex-wrap items-center gap-2">
          {[
            { id: "1d", label: "Hôm nay" },
            { id: "7d", label: "7 ngày" },
            { id: "30d", label: "30 ngày" },
            { id: "month", label: "Tháng này" },
          ].map((p) => (
            <button
              key={p.id}
              type="button"
              onClick={() => handlePresetClick(p.id)}
              className="px-3 py-1.5 rounded-lg text-xs font-semibold transition-colors cursor-pointer"
              style={{
                background: preset === p.id ? "var(--primary)" : "var(--secondary)",
                color: preset === p.id ? "white" : "var(--foreground)",
              }}
            >
              {p.label}
            </button>
          ))}

          <div className="flex items-center gap-1.5 ml-1">
            <input
              type="date"
              value={dateRange.tuNgay}
              onChange={(e) => {
                setLoading(true);
                setPreset("custom");
                setDateRange((prev) => ({ ...prev, tuNgay: e.target.value }));
              }}
              className="text-xs border rounded-lg px-2 py-1.5 bg-white"
              style={{ borderColor: "var(--border)" }}
            />
            <span className="text-xs" style={{ color: "var(--muted-foreground)" }}>
              →
            </span>
            <input
              type="date"
              value={dateRange.denNgay}
              onChange={(e) => {
                setLoading(true);
                setPreset("custom");
                setDateRange((prev) => ({ ...prev, denNgay: e.target.value }));
              }}
              className="text-xs border rounded-lg px-2 py-1.5 bg-white"
              style={{ borderColor: "var(--border)" }}
            />
          </div>

          <select
            value={branchFilter}
            onChange={(e) => {
              setLoading(true);
              setBranchFilter(e.target.value);
            }}
            className="text-xs border rounded-lg px-2.5 py-1.5 bg-white font-semibold"
            style={{ borderColor: "var(--border)" }}
          >
            {isAdmin && <option value="ALL">Tất cả chi nhánh</option>}
            {chi_nhanh.map((cn) => (
              <option key={cn.maChiNhanh} value={String(cn.maChiNhanh)}>
                {cn.tenChiNhanh}
              </option>
            ))}
          </select>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => {
              setLoading(true);
              setReloadTick((t) => t + 1);
            }}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border text-xs font-semibold bg-white hover:bg-[var(--secondary)] cursor-pointer"
            style={{ borderColor: "var(--border)" }}
          >
            <RefreshCw size={13} className={loading ? "animate-spin" : ""} />
            Làm mới
          </button>

          {hasPermission("REPORT_EXPORT") && (
            <button
              type="button"
              onClick={handleExportCsv}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border text-xs font-semibold bg-white hover:bg-[var(--secondary)] cursor-pointer"
              style={{ borderColor: "var(--border)" }}
            >
              <Download size={13} />
              Xuất CSV
            </button>
          )}

          {hasPermission("INVOICE_MANAGE") && (
            <button
              type="button"
              onClick={() => onNavigate?.("tao_hoa_don")}
              className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-lg text-xs font-semibold text-white cursor-pointer"
              style={{ background: "var(--primary)" }}
            >
              <Plus size={14} />
              Tạo hóa đơn POS
            </button>
          )}
        </div>
      </div>

      {error && (
        <div className="p-3 rounded-xl bg-red-50 text-red-700 border border-red-200 text-xs font-medium">
          {error}
        </div>
      )}

      {/* 6 KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-3">
        <KpiCard
          label="Doanh thu kỳ chọn"
          value={dinhDangTienRutGon(kpis.tongDoanhThu)}
          sub={`Kỳ trước: ${dinhDangTienRutGon(kpis.doanhThuKyTruoc)}`}
          icon={DollarSign}
          color="#D4962B"
          badge={
            <span
              className={`inline-flex items-center gap-0.5 px-1.5 py-0.5 rounded text-[11px] font-bold ${
                growthPositive
                  ? "bg-emerald-50 text-emerald-700"
                  : "bg-red-50 text-red-700"
              }`}
            >
              {growthPositive ? (
                <TrendingUp size={11} />
              ) : (
                <TrendingDown size={11} />
              )}
              {growthPositive ? `+${growthPct}%` : `${growthPct}%`}
            </span>
          }
        />

        <KpiCard
          label="Doanh thu hôm nay"
          value={dinhDangTienRutGon(kpis.doanhThuHomNay)}
          sub={`${kpis.tongChiNhanhHoatDong || 0} chi nhánh hoạt động`}
          icon={TrendingUp}
          color="#10B981"
        />

        <KpiCard
          label="Hóa đơn trong kỳ"
          value={kpis.tongHoaDon ?? 0}
          sub={`${kpis.hoaDonHoanThanh ?? 0} hoàn thành · ${kpis.hoaDonDangPhucVu ?? 0} đang phục vụ`}
          icon={FileText}
          color="#2563EB"
        />

        <KpiCard
          label="Trung bình / hóa đơn"
          value={dinhDangTien(kpis.giaTriTrungBinhDon)}
          sub={`Đã hủy: ${kpis.hoaDonDaHuy ?? 0} hóa đơn`}
          icon={Award}
          color="#8B5CF6"
        />

        <KpiCard
          label="Đặt lịch trong kỳ"
          value={kpis.tongDatLich ?? 0}
          sub={`Chờ duyệt: ${kpis.datLichChoXacNhan ?? 0} · Đang ăn: ${kpis.datLichDangPhucVu ?? 0}`}
          icon={CalendarClock}
          color="#F59E0B"
        />

        <KpiCard
          label="Công suất bàn hiện tại"
          value={`${kpis.banDangPhucVu ?? 0}/${kpis.tongBan ?? 0}`}
          sub={`Trống ${kpis.banTrong ?? 0} bàn · ${kpis.tongKhachHang ?? 0} khách`}
          icon={Armchair}
          color="#EF4444"
          badge={
            <span className="px-1.5 py-0.5 rounded bg-amber-50 text-amber-800 text-[11px] font-bold">
              {kpis.tyLeLapDayBanPct ?? 0}%
            </span>
          }
        />
      </div>

      {/* Quick Shortcuts Strip */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
        <button
          type="button"
          onClick={() => onNavigate?.("dat_lich")}
          className="bg-white border rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
          style={{ borderColor: "var(--border)" }}
        >
          <span className="flex items-center gap-2">
            <CalendarClock size={14} style={{ color: "var(--primary)" }} />
            Lịch đặt chờ duyệt
          </span>
          <span className="px-2 py-0.5 rounded-full bg-blue-50 text-blue-700 font-bold">
            {kpis.datLichChoXacNhan ?? 0}
          </span>
        </button>

        <button
          type="button"
          onClick={() => onNavigate?.("ban")}
          className="bg-white border rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
          style={{ borderColor: "var(--border)" }}
        >
          <span className="flex items-center gap-2">
            <Armchair size={14} style={{ color: "var(--primary)" }} />
            Sơ đồ bàn phục vụ
          </span>
          <span className="px-2 py-0.5 rounded-full bg-amber-50 text-amber-800 font-bold">
            {kpis.banTrong ?? 0} trống
          </span>
        </button>

        <button
          type="button"
          onClick={() => onNavigate?.("mon_an")}
          className="bg-white border rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
          style={{ borderColor: "var(--border)" }}
        >
          <span className="flex items-center gap-2">
            <Utensils size={14} style={{ color: "var(--primary)" }} />
            Thực đơn hệ thống
          </span>
          <span className="px-2 py-0.5 rounded-full bg-emerald-50 text-emerald-700 font-bold">
            {kpis.tongMatHang ?? 0} món
          </span>
        </button>

        {hasPermission("RBAC_MANAGE") ? (
          <button
            type="button"
            onClick={() => onNavigate?.("phan_quyen")}
            className="bg-white border rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
            style={{ borderColor: "var(--border)" }}
          >
            <span className="flex items-center gap-2">
              <ShieldCheck size={14} style={{ color: "#7C3AED" }} />
              Phân quyền RBAC
            </span>
            <span className="px-2 py-0.5 rounded-full bg-purple-50 text-purple-700 font-bold">
              {kpis.tongNhanVien ?? 0} nhân sự
            </span>
          </button>
        ) : (
          <button
            type="button"
            onClick={() => onNavigate?.("hoa_don")}
            className="bg-white border rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
            style={{ borderColor: "var(--border)" }}
          >
            <span className="flex items-center gap-2">
              <Users size={14} style={{ color: "var(--primary)" }} />
              Hóa đơn đang mở
            </span>
            <span className="px-2 py-0.5 rounded-full bg-amber-50 text-amber-800 font-bold">
              {kpis.hoaDonDangPhucVu ?? 0}
            </span>
          </button>
        )}
      </div>

      {/* Row 1 Charts: Daily Trend (2/3) + Revenue Source Donut (1/3) */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        <div
          className="lg:col-span-2 bg-white rounded-xl border p-5"
          style={{ borderColor: "var(--border)" }}
        >
          <div className="flex flex-wrap items-center justify-between gap-2 mb-4">
            <div>
              <h3 className="text-sm font-bold">
                Biểu đồ xu hướng theo ngày
              </h3>
              <p className="text-xs" style={{ color: "var(--muted-foreground)" }}>
                Từ {dinhDangNgay(dateRange.tuNgay)} đến {dinhDangNgay(dateRange.denNgay)}
              </p>
            </div>
            <div className="flex items-center gap-1 bg-[var(--secondary)] p-1 rounded-lg">
              {[
                { id: "doanhThu", label: "Doanh thu" },
                { id: "soHoaDon", label: "Số hóa đơn" },
              ].map((m) => (
                <button
                  key={m.id}
                  type="button"
                  onClick={() => setChartMetric(m.id)}
                  className="px-2.5 py-1 rounded text-xs font-semibold cursor-pointer"
                  style={{
                    background: chartMetric === m.id ? "white" : "transparent",
                    color:
                      chartMetric === m.id
                        ? "var(--primary)"
                        : "var(--muted-foreground)",
                  }}
                >
                  {m.label}
                </button>
              ))}
            </div>
          </div>

          <div className="h-64">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={dailySeries}>
                <defs>
                  <linearGradient id="revGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#D4962B" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#D4962B" stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#f0e8dc" />
                <XAxis dataKey="ngayLabel" tick={{ fontSize: 11 }} />
                <YAxis
                  tick={{ fontSize: 11 }}
                  tickFormatter={(v) =>
                    chartMetric === "doanhThu" ? dinhDangTienRutGon(v) : v
                  }
                />
                <Tooltip
                  contentStyle={tooltipStyle}
                  formatter={(v) =>
                    chartMetric === "doanhThu"
                      ? [dinhDangTien(v), "Doanh thu"]
                      : [v, "Số hóa đơn"]
                  }
                />
                <Area
                  type="monotone"
                  dataKey={chartMetric === "doanhThu" ? "doanhThuNum" : "soHoaDonNum"}
                  stroke="#D4962B"
                  strokeWidth={2.5}
                  fill="url(#revGrad)"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div
          className="bg-white rounded-xl border p-5 flex flex-col justify-between"
          style={{ borderColor: "var(--border)" }}
        >
          <div>
            <h3 className="text-sm font-bold">Doanh thu theo nguồn</h3>
            <p className="text-xs" style={{ color: "var(--muted-foreground)" }}>
              So sánh khách đặt lịch trước và khách vãng lai
            </p>
          </div>

          <div className="h-48">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={sourceSeries}
                  dataKey="valueNum"
                  nameKey="label"
                  innerRadius={48}
                  outerRadius={76}
                  paddingAngle={4}
                >
                  {sourceSeries.map((entry, idx) => (
                    <Cell
                      key={entry.nguon}
                      fill={CHART_COLORS[idx % CHART_COLORS.length]}
                    />
                  ))}
                </Pie>
                <Tooltip
                  contentStyle={tooltipStyle}
                  formatter={(v) => dinhDangTien(v)}
                />
              </PieChart>
            </ResponsiveContainer>
          </div>

          <div className="flex flex-col gap-2">
            {sourceSeries.map((s, idx) => (
              <div
                key={s.nguon}
                className="flex items-center justify-between text-xs"
              >
                <span className="flex items-center gap-2">
                  <span
                    className="w-2.5 h-2.5 rounded-full"
                    style={{
                      background: CHART_COLORS[idx % CHART_COLORS.length],
                    }}
                  />
                  {s.label} ({s.soHoaDon} đơn)
                </span>
                <span className="font-bold">{dinhDangTien(s.valueNum)}</span>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Row 2: Branch Performance + Top Selling Items & Category Breakdown */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        <div
          className="bg-white rounded-xl border p-5 flex flex-col gap-4"
          style={{ borderColor: "var(--border)" }}
        >
          <div>
            <h3 className="text-sm font-bold flex items-center gap-1.5">
              <Building2 size={15} style={{ color: "var(--primary)" }} />
              Hiệu suất theo chi nhánh
            </h3>
            <p className="text-xs" style={{ color: "var(--muted-foreground)" }}>
              Doanh thu kỳ chọn và tỷ lệ bàn đang phục vụ
            </p>
          </div>

          <div className="h-44">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={branchSeries}>
                <CartesianGrid strokeDasharray="3 3" stroke="#f0e8dc" />
                <XAxis dataKey="shortName" tick={{ fontSize: 10 }} />
                <YAxis
                  tick={{ fontSize: 10 }}
                  tickFormatter={(v) => dinhDangTienRutGon(v)}
                />
                <Tooltip
                  contentStyle={tooltipStyle}
                  formatter={(v) => [dinhDangTien(v), "Doanh thu"]}
                />
                <Bar
                  dataKey="doanhThuNum"
                  fill="#D4962B"
                  radius={[6, 6, 0, 0]}
                />
              </BarChart>
            </ResponsiveContainer>
          </div>

          <div className="flex flex-col gap-2.5">
            {branchSeries.map((b) => {
              const occ =
                b.tongBan > 0
                  ? Math.round((b.banDangPhucVu / b.tongBan) * 100)
                  : 0;
              return (
                <div key={b.maChiNhanh} className="text-xs">
                  <div className="flex justify-between mb-1">
                    <span className="font-semibold truncate">{b.tenChiNhanh}</span>
                    <span style={{ color: "var(--muted-foreground)" }}>
                      {b.banDangPhucVu}/{b.tongBan} bàn ({occ}%)
                    </span>
                  </div>
                  <div className="w-full h-1.5 rounded-full bg-slate-100 overflow-hidden">
                    <div
                      className="h-full rounded-full"
                      style={{
                        width: `${occ}%`,
                        background: "var(--primary)",
                      }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        <div
          className="bg-white rounded-xl border p-5 flex flex-col gap-3"
          style={{ borderColor: "var(--border)" }}
        >
          <div>
            <h3 className="text-sm font-bold flex items-center gap-1.5">
              <Award size={15} style={{ color: "var(--primary)" }} />
              Top món bán chạy nhất
            </h3>
            <p className="text-xs" style={{ color: "var(--muted-foreground)" }}>
              Xếp hạng theo doanh thu các hóa đơn hoàn thành
            </p>
          </div>

          {topItems.length === 0 ? (
            <div
              className="text-xs py-10 text-center"
              style={{ color: "var(--muted-foreground)" }}
            >
              Chưa có dữ liệu bán hàng trong khoảng thời gian này.
            </div>
          ) : (
            <div className="flex flex-col gap-2.5 overflow-y-auto max-h-80">
              {topItems.map((item, idx) => (
                <div
                  key={item.maMatHang}
                  className="flex items-center gap-2.5 p-2 rounded-lg border"
                  style={{ borderColor: "var(--border)" }}
                >
                  <span
                    className="w-6 h-6 rounded-full flex items-center justify-center text-xs font-bold shrink-0"
                    style={{
                      background: idx < 3 ? "var(--primary-light)" : "var(--secondary)",
                      color: idx < 3 ? "var(--primary)" : "var(--muted-foreground)",
                    }}
                  >
                    {idx + 1}
                  </span>
                  <img
                    src={item.anhMinhHoa || "/food-placeholder.svg"}
                    alt={item.tenMatHang}
                    className="w-9 h-9 rounded-lg object-cover shrink-0"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-semibold truncate">
                      {item.tenMatHang}
                    </div>
                    <div
                      className="text-[11px]"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      {ITEM_TYPE_LABEL[item.loaiMatHang] || item.loaiMatHang} · SL:{" "}
                      {item.soLuongBan}
                    </div>
                  </div>
                  <div
                    className="text-xs font-bold shrink-0"
                    style={{ color: "var(--primary)" }}
                  >
                    {dinhDangTienRutGon(item.doanhThu)}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        {/* Category Mix + Peak Booking Hours */}
        <div className="flex flex-col gap-4">
          <div
            className="bg-white rounded-xl border p-5"
            style={{ borderColor: "var(--border)" }}
          >
            <h3 className="text-sm font-bold mb-1">Cơ cấu theo loại mặt hàng</h3>
            <div className="h-36">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={categorySeries}
                    dataKey="valueNum"
                    nameKey="label"
                    innerRadius={34}
                    outerRadius={56}
                    paddingAngle={3}
                  >
                    {categorySeries.map((entry, idx) => (
                      <Cell
                        key={entry.loai}
                        fill={CHART_COLORS[idx % CHART_COLORS.length]}
                      />
                    ))}
                  </Pie>
                  <Tooltip
                    contentStyle={tooltipStyle}
                    formatter={(v) => dinhDangTien(v)}
                  />
                </PieChart>
              </ResponsiveContainer>
            </div>
            <div className="flex flex-wrap gap-3 justify-center text-[11px]">
              {categorySeries.map((c, idx) => (
                <span key={c.loai} className="flex items-center gap-1">
                  <span
                    className="w-2 h-2 rounded-full"
                    style={{ background: CHART_COLORS[idx % CHART_COLORS.length] }}
                  />
                  {c.label}: <strong>{dinhDangTienRutGon(c.valueNum)}</strong>
                </span>
              ))}
            </div>
          </div>

          <div
            className="bg-white rounded-xl border p-5 flex-1"
            style={{ borderColor: "var(--border)" }}
          >
            <h3 className="text-sm font-bold flex items-center gap-1.5 mb-2">
              <Clock size={14} style={{ color: "var(--primary)" }} />
              Khung giờ đặt bàn cao điểm
            </h3>
            {peakHours.length === 0 ? (
              <div
                className="text-xs py-6 text-center"
                style={{ color: "var(--muted-foreground)" }}
              >
                Chưa có dữ liệu đặt lịch theo giờ.
              </div>
            ) : (
              <div className="h-36">
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={peakHours}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#f0e8dc" />
                    <XAxis dataKey="khungGio" tick={{ fontSize: 10 }} />
                    <YAxis allowDecimals={false} tick={{ fontSize: 10 }} />
                    <Tooltip contentStyle={tooltipStyle} />
                    <Bar
                      dataKey="tongKhach"
                      name="Số khách"
                      fill="#2563EB"
                      radius={[4, 4, 0, 0]}
                    />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Row 3: Operational Tables + Alerts */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        {/* Recent Invoices */}
        <div
          className="bg-white rounded-xl border p-5 flex flex-col gap-3"
          style={{ borderColor: "var(--border)" }}
        >
          <div className="flex items-center justify-between">
            <h3 className="text-sm font-bold">Hóa đơn gần đây</h3>
            <button
              type="button"
              onClick={() => onNavigate?.("hoa_don")}
              className="text-xs font-semibold cursor-pointer"
              style={{ color: "var(--primary)" }}
            >
              Xem tất cả →
            </button>
          </div>
          <div className="flex flex-col gap-2">
            {recentInvoices.length === 0 ? (
              <div
                className="text-xs py-6 text-center"
                style={{ color: "var(--muted-foreground)" }}
              >
                Chưa có hóa đơn.
              </div>
            ) : (
              recentInvoices.map((inv) => {
                const st =
                  INVOICE_STATUS_META[inv.trangThai] ||
                  INVOICE_STATUS_META.DANG_XU_LY;
                return (
                  <button
                    key={inv.maHoaDon}
                    type="button"
                    onClick={() => {
                      onSelectInvoice?.(inv.maHoaDon);
                      onNavigate?.("chi_tiet_hoa_don");
                    }}
                    className="w-full text-left flex items-center justify-between p-2.5 rounded-lg border hover:bg-[var(--secondary)] cursor-pointer"
                    style={{ borderColor: "var(--border)" }}
                  >
                    <div className="min-w-0">
                      <div className="text-xs font-bold">
                        #{inv.maHoaDon} · {inv.tenKhachHang}
                      </div>
                      <div
                        className="text-[11px] truncate"
                        style={{ color: "var(--muted-foreground)" }}
                      >
                        Bàn {inv.maBan || "—"} · {dinhDangNgayGio(inv.ngayLapHoaDon)}
                      </div>
                    </div>
                    <div className="text-right shrink-0 ml-2">
                      <div className="text-xs font-bold">
                        {dinhDangTien(inv.tongTien)}
                      </div>
                      <span
                        className="inline-block px-1.5 py-0.5 rounded text-[10px] font-semibold"
                        style={{ background: st.bg, color: st.text }}
                      >
                        {st.label}
                      </span>
                    </div>
                  </button>
                );
              })
            )}
          </div>
        </div>

        {/* Upcoming Bookings */}
        <div
          className="bg-white rounded-xl border p-5 flex flex-col gap-3"
          style={{ borderColor: "var(--border)" }}
        >
          <div className="flex items-center justify-between">
            <h3 className="text-sm font-bold">Lịch đặt sắp tới & chờ duyệt</h3>
            <button
              type="button"
              onClick={() => onNavigate?.("dat_lich")}
              className="text-xs font-semibold cursor-pointer"
              style={{ color: "var(--primary)" }}
            >
              Xử lý ngay →
            </button>
          </div>
          <div className="flex flex-col gap-2">
            {upcomingBookings.length === 0 ? (
              <div
                className="text-xs py-6 text-center"
                style={{ color: "var(--muted-foreground)" }}
              >
                Không có lịch đặt nào đang chờ.
              </div>
            ) : (
              upcomingBookings.map((dl) => {
                const st =
                  BOOKING_STATUS_META[dl.trangThai] ||
                  BOOKING_STATUS_META.CHO_XAC_NHAN;
                return (
                  <div
                    key={dl.maDatLich}
                    className="flex items-center justify-between p-2.5 rounded-lg border"
                    style={{ borderColor: "var(--border)" }}
                  >
                    <div className="min-w-0">
                      <div className="text-xs font-bold truncate">
                        #{dl.maDatLich} · {dl.tenKhachHang} ({dl.soKhach} khách)
                      </div>
                      <div
                        className="text-[11px] truncate"
                        style={{ color: "var(--muted-foreground)" }}
                      >
                        {dinhDangNgay(dl.ngay)} {String(dl.gio || "").slice(0, 5)} ·{" "}
                        {dl.tenChiNhanh}
                      </div>
                    </div>
                    <span
                      className="px-2 py-0.5 rounded text-[10px] font-semibold shrink-0 ml-2"
                      style={{ background: st.bg, color: st.text }}
                    >
                      {st.label}
                    </span>
                  </div>
                );
              })
            )}
          </div>
        </div>

        {/* Menu Alerts + Booking Status Summary */}
        <div className="flex flex-col gap-4">
          <div
            className="bg-white rounded-xl border p-5 flex flex-col gap-2.5"
            style={{ borderColor: "var(--border)" }}
          >
            <div className="flex items-center justify-between">
              <h3 className="text-sm font-bold flex items-center gap-1.5">
                <AlertTriangle size={14} className="text-amber-600" />
                Cảnh báo thực đơn ({menuAlerts.length})
              </h3>
              <button
                type="button"
                onClick={() => onNavigate?.("mon_an")}
                className="text-xs font-semibold cursor-pointer"
                style={{ color: "var(--primary)" }}
              >
                Cập nhật →
              </button>
            </div>
            {menuAlerts.length === 0 ? (
              <div
                className="text-xs py-3"
                style={{ color: "var(--muted-foreground)" }}
              >
                Tất cả món ăn đang phục vụ bình thường.
              </div>
            ) : (
              menuAlerts.map((a) => (
                <div
                  key={`${a.maChiNhanh}-${a.maMatHang}`}
                  className="flex items-center justify-between p-2 rounded-lg bg-amber-50/70 border border-amber-200 text-xs"
                >
                  <div className="min-w-0">
                    <div className="font-semibold truncate">{a.tenMatHang}</div>
                    <div className="text-[11px] text-amber-800 truncate">
                      {a.tenChiNhanh}
                    </div>
                  </div>
                  <span className="px-2 py-0.5 rounded bg-red-100 text-red-700 text-[10px] font-bold shrink-0 ml-2">
                    {a.trangThaiMatHang === "HET_HANG"
                      ? "Hết hàng"
                      : "Ngưng bán"}
                  </span>
                </div>
              ))
            )}
          </div>

          <div
            className="bg-white rounded-xl border p-5 flex flex-col gap-2"
            style={{ borderColor: "var(--border)" }}
          >
            <h3 className="text-sm font-bold mb-1">Phân bổ trạng thái đặt lịch</h3>
            <div className="grid grid-cols-2 gap-2 text-xs">
              {bookingStatuses.map((b) => {
                const st =
                  BOOKING_STATUS_META[b.trangThai] ||
                  BOOKING_STATUS_META.CHO_XAC_NHAN;
                return (
                  <div
                    key={b.trangThai}
                    className="flex items-center justify-between px-2.5 py-1.5 rounded-lg"
                    style={{ background: st.bg, color: st.text }}
                  >
                    <span className="font-medium truncate">{b.label}</span>
                    <span className="font-bold ml-1">{b.soLuong}</span>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default Dashboard;
