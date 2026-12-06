import { useState } from "react";
import {
  ChevronDown,
  Building2,
  Home,
  ShieldCheck,
  LogOut,
} from "lucide-react";
import { useAuth } from "../../contexts/AuthContext";
import { ROLE_META, getRoleLabel } from "../../utils/rbac";

function Header({
  title,
  selectedBranchId,
  onSelectBranch,
  chi_nhanh = [],
  loadingBranches = false,
  onQuayVeTrangChu,
  onNavigate,
  onDangXuat,
}) {
  const { nguoiDung, hasPermission } = useAuth();
  const [menuOpen, setMenuOpen] = useState(false);

  const now = new Date();
  const dateStr = now.toLocaleDateString("vi-VN", {
    weekday: "long",
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
  });

  const hoTen = [nguoiDung?.ho, nguoiDung?.ten].filter(Boolean).join(" ").trim();
  const tenHienThi = hoTen || nguoiDung?.taiKhoan || "Người dùng";
  const tenVietTat = tenHienThi.slice(0, 2).toUpperCase();
  const tenVaiTro = getRoleLabel(nguoiDung?.vaiTro);
  const roleMeta = ROLE_META[nguoiDung?.vaiTro] || ROLE_META.KHACH_HANG;

  return (
    <header
      className="h-13 shrink-0 flex items-center justify-between px-6 bg-white border-b relative z-20"
      style={{
        borderColor: "var(--border)",
      }}
    >
      <div>
        <h1
          className="text-sm font-700 leading-tight"
          style={{
            color: "var(--foreground)",
          }}
        >
          {title}
        </h1>
        <div
          className="text-xs"
          style={{
            color: "var(--muted-foreground)",
          }}
        >
          {dateStr}
        </div>
      </div>

      <div className="flex items-center gap-3">
        {onQuayVeTrangChu && (
          <button
            type="button"
            onClick={onQuayVeTrangChu}
            className="hidden sm:inline-flex items-center gap-1.5 px-2.5 py-1.5 rounded-lg border text-xs font-semibold hover:bg-[var(--secondary)] cursor-pointer"
            style={{
              borderColor: "var(--border)",
              color: "var(--foreground)",
            }}
            title="Quay về trang khách hàng"
          >
            <Home size={13} style={{ color: "var(--primary)" }} />
            <span>Trang chủ</span>
          </button>
        )}

        {/* Khung chọn chi nhánh */}
        <div
          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg border text-xs font-semibold bg-white shadow-xs"
          style={{
            borderColor: "var(--border)",
          }}
        >
          <Building2 size={15} style={{ color: "var(--primary)" }} />
          <select
            value={selectedBranchId || ""}
            onChange={(e) => onSelectBranch?.(e.target.value)}
            disabled={loadingBranches || chi_nhanh.length === 0}
            className="bg-transparent outline-none cursor-pointer text-xs font-600 pr-1"
            style={{
              color: "var(--foreground)",
            }}
            title="Chi nhánh đang làm việc"
          >
            {loadingBranches && <option value="">Đang tải chi nhánh...</option>}
            {!loadingBranches && chi_nhanh.length === 0 && (
              <option value="">Không có chi nhánh</option>
            )}
            {chi_nhanh.map((b) => (
              <option key={b.maChiNhanh} value={b.maChiNhanh}>
                {b.tenChiNhanh}
              </option>
            ))}
          </select>
        </div>

        {/* User Menu */}
        <div className="relative">
          <button
            type="button"
            onClick={() => setMenuOpen((prev) => !prev)}
            className="flex items-center gap-2 pl-3 border-l cursor-pointer"
            style={{
              borderColor: "var(--border)",
            }}
          >
            <div
              className="w-7 h-7 rounded-full flex items-center justify-center text-xs font-700 text-white shrink-0"
              style={{
                background: "var(--primary)",
              }}
            >
              {tenVietTat}
            </div>
            <div className="text-left">
              <div
                className="text-xs font-600 leading-tight"
                style={{
                  color: "var(--foreground)",
                }}
              >
                {tenHienThi}
              </div>
              <div
                className="text-[11px] leading-tight font-semibold"
                style={{ color: roleMeta.color }}
              >
                {tenVaiTro}
              </div>
            </div>
            <ChevronDown
              size={13}
              style={{
                color: "var(--muted-foreground)",
              }}
            />
          </button>

          {menuOpen && (
            <div
              className="absolute right-0 mt-2 w-48 bg-white rounded-xl border shadow-lg py-1.5 text-xs z-30"
              style={{ borderColor: "var(--border)" }}
            >
              {hasPermission("RBAC_MANAGE") && (
                <button
                  type="button"
                  onClick={() => {
                    setMenuOpen(false);
                    onNavigate?.("phan_quyen");
                  }}
                  className="w-full px-3.5 py-2 text-left flex items-center gap-2 hover:bg-[var(--secondary)] cursor-pointer"
                >
                  <ShieldCheck size={14} style={{ color: "#7C3AED" }} />
                  <span>Phân quyền & JWT</span>
                </button>
              )}
              {onQuayVeTrangChu && (
                <button
                  type="button"
                  onClick={() => {
                    setMenuOpen(false);
                    onQuayVeTrangChu();
                  }}
                  className="w-full px-3.5 py-2 text-left flex items-center gap-2 hover:bg-[var(--secondary)] cursor-pointer"
                >
                  <Home size={14} style={{ color: "var(--primary)" }} />
                  <span>Trang chủ L'Délice</span>
                </button>
              )}
              <button
                type="button"
                onClick={() => {
                  setMenuOpen(false);
                  onDangXuat?.();
                }}
                className="w-full px-3.5 py-2 text-left flex items-center gap-2 text-red-600 hover:bg-red-50 cursor-pointer"
              >
                <LogOut size={14} />
                <span>Đăng xuất</span>
              </button>
            </div>
          )}
        </div>
      </div>
    </header>
  );
}

export { Header as default };
