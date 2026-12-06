import { useState, useEffect, useMemo } from "react";
import {
  ShieldCheck,
  KeyRound,
  Users,
  Search,
  RefreshCw,
  LogOut,
  Lock,
  Unlock,
  CheckCircle2,
  AlertCircle,
  Check,
  Minus,
} from "lucide-react";
import {
  layDanhSachNguoiDung,
  doiVaiTroNguoiDung,
  doiTrangThaiNguoiDung,
  layMaTranRbac,
} from "../../services/nguoiDung.service";
import {
  layToken,
  layRefreshToken,
  lamMoiToken,
  giaiMaJwt,
} from "../../services/xacThuc.service";
import { useAuth } from "../../contexts/AuthContext";
import { ROLE_META, getRoleLabel } from "../../utils/rbac";

function readTokenSnapshot() {
  const accessToken = layToken();
  const refreshToken = layRefreshToken();
  const accessClaims = giaiMaJwt(accessToken);
  const refreshClaims = giaiMaJwt(refreshToken);
  const nowSec = Math.floor(Date.now() / 1000);
  return {
    hasAccessToken: Boolean(accessToken),
    hasRefreshToken: Boolean(refreshToken),
    accessClaims,
    refreshClaims,
    accessRemainingMin: accessClaims?.exp
      ? Math.max(0, Math.round((accessClaims.exp - nowSec) / 60))
      : null,
    refreshRemainingDays: refreshClaims?.exp
      ? Math.max(0, Math.round((refreshClaims.exp - nowSec) / 86400))
      : null,
  };
}

function formatEpoch(sec) {
  if (!sec) return "—";
  return new Date(sec * 1000).toLocaleString("vi-VN");
}

function PhanQuyen() {
  const { nguoiDung, permissions, dangXuatTatCa } = useAuth();
  const [activeTab, setActiveTab] = useState("users");
  const [users, setUsers] = useState([]);
  const [matrix, setMatrix] = useState(null);
  const [loading, setLoading] = useState(true);
  const [busyUserId, setBusyUserId] = useState(null);
  const [search, setSearch] = useState("");
  const [roleFilter, setRoleFilter] = useState("ALL");
  const [banner, setBanner] = useState(null);
  const [tokenSnapshot, setTokenSnapshot] = useState(readTokenSnapshot);
  const [refreshingJwt, setRefreshingJwt] = useState(false);
  const [confirmLogoutAll, setConfirmLogoutAll] = useState(false);

  const taiDuLieu = async () => {
    setLoading(true);
    try {
      const [dsUsers, rbacData] = await Promise.all([
        layDanhSachNguoiDung(),
        layMaTranRbac(),
      ]);
      setUsers(Array.isArray(dsUsers) ? dsUsers : []);
      setMatrix(rbacData || null);
    } catch (err) {
      setBanner({
        type: "error",
        text:
          err.response?.data?.message ||
          "Không thể tải dữ liệu phân quyền RBAC!",
      });
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const [dsUsers, rbacData] = await Promise.all([
          layDanhSachNguoiDung(),
          layMaTranRbac(),
        ]);
        if (!cancelled) {
          setUsers(Array.isArray(dsUsers) ? dsUsers : []);
          setMatrix(rbacData || null);
        }
      } catch (err) {
        if (!cancelled) {
          setBanner({
            type: "error",
            text:
              err.response?.data?.message ||
              "Không thể tải dữ liệu phân quyền RBAC!",
          });
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  const summary = useMemo(() => {
    const adminCount = users.filter((u) => u.vaiTro === "ADMIN").length;
    const quanLyCount = users.filter((u) => u.vaiTro === "QUAN_LY").length;
    const khachCount = users.filter((u) => u.vaiTro === "KHACH_HANG").length;
    const lockedCount = users.filter((u) => !u.trangThai).length;
    return { adminCount, quanLyCount, khachCount, lockedCount };
  }, [users]);

  const filteredUsers = useMemo(() => {
    const q = search.trim().toLowerCase();
    return users.filter((u) => {
      if (roleFilter !== "ALL" && u.vaiTro !== roleFilter) return false;
      if (!q) return true;
      const fullName = `${u.ho || ""} ${u.ten || ""}`.toLowerCase();
      return (
        fullName.includes(q) ||
        (u.taiKhoan || "").toLowerCase().includes(q) ||
        (u.email || "").toLowerCase().includes(q) ||
        (u.soDienThoai || "").includes(q)
      );
    });
  }, [users, search, roleFilter]);

  const permissionsByModule = useMemo(() => {
    const list = matrix?.permissions || [];
    const grouped = {};
    list.forEach((p) => {
      if (!grouped[p.module]) grouped[p.module] = [];
      grouped[p.module].push(p);
    });
    return Object.entries(grouped);
  }, [matrix]);

  const handleRoleChange = async (user, nextRole) => {
    if (user.vaiTro === nextRole) return;
    setBusyUserId(user.maNguoiDung);
    setBanner(null);
    try {
      const updated = await doiVaiTroNguoiDung(user.maNguoiDung, nextRole);
      setUsers((prev) =>
        prev.map((u) => (u.maNguoiDung === user.maNguoiDung ? updated : u)),
      );
      setBanner({
        type: "success",
        text: `Đã đổi vai trò tài khoản "${user.taiKhoan}" sang ${getRoleLabel(nextRole)} và thu hồi các refresh token cũ.`,
      });
      const latestMatrix = await layMaTranRbac().catch(() => null);
      if (latestMatrix) setMatrix(latestMatrix);
    } catch (err) {
      setBanner({
        type: "error",
        text:
          err.response?.data?.message ||
          "Không thể cập nhật vai trò cho tài khoản này!",
      });
    } finally {
      setBusyUserId(null);
    }
  };

  const handleToggleStatus = async (user) => {
    setBusyUserId(user.maNguoiDung);
    setBanner(null);
    try {
      const updated = await doiTrangThaiNguoiDung(user.maNguoiDung);
      setUsers((prev) =>
        prev.map((u) => (u.maNguoiDung === user.maNguoiDung ? updated : u)),
      );
      setBanner({
        type: "success",
        text: updated.trangThai
          ? `Đã mở khóa tài khoản "${user.taiKhoan}".`
          : `Đã khóa tài khoản "${user.taiKhoan}" và thu hồi toàn bộ phiên đăng nhập.`,
      });
    } catch (err) {
      setBanner({
        type: "error",
        text:
          err.response?.data?.message ||
          "Không thể thay đổi trạng thái tài khoản!",
      });
    } finally {
      setBusyUserId(null);
    }
  };

  const handleManualRefreshJwt = async () => {
    setRefreshingJwt(true);
    setBanner(null);
    try {
      await lamMoiToken();
      setTokenSnapshot(readTokenSnapshot());
      setBanner({
        type: "success",
        text: "Đã xoay vòng Refresh Token và cấp mới Access Token thành công!",
      });
    } catch (err) {
      setBanner({
        type: "error",
        text:
          err.response?.data?.message ||
          "Làm mới JWT thất bại! Vui lòng đăng nhập lại.",
      });
    } finally {
      setRefreshingJwt(false);
    }
  };

  const handleLogoutAll = async () => {
    await dangXuatTatCa();
  };

  return (
    <div className="p-5 flex flex-col gap-5 max-w-7xl mx-auto">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2
            className="text-base font-bold flex items-center gap-2"
            style={{ color: "var(--foreground)" }}
          >
            <ShieldCheck size={18} style={{ color: "var(--primary)" }} />
            Quản lý phân quyền RBAC & Phiên JWT
          </h2>
          <p
            className="text-xs mt-0.5"
            style={{ color: "var(--muted-foreground)" }}
          >
            Kiểm soát vai trò truy cập hệ thống, ma trận quyền hạn và xoay vòng
            Refresh Token bảo mật
          </p>
        </div>

        <button
          type="button"
          onClick={taiDuLieu}
          disabled={loading}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border text-xs font-semibold bg-white hover:bg-[var(--secondary)] cursor-pointer"
          style={{ borderColor: "var(--border)", color: "var(--foreground)" }}
        >
          <RefreshCw size={13} className={loading ? "animate-spin" : ""} />
          Làm mới dữ liệu
        </button>
      </div>

      {/* Summary Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        {[
          {
            label: "Quản trị viên (ADMIN)",
            value: summary.adminCount,
            color: "#7C3AED",
            bg: "rgba(139, 92, 246, 0.12)",
          },
          {
            label: "Quản lý / POS",
            value: summary.quanLyCount,
            color: "#B45309",
            bg: "rgba(212, 150, 43, 0.14)",
          },
          {
            label: "Khách hàng",
            value: summary.khachCount,
            color: "#059669",
            bg: "rgba(16, 185, 129, 0.12)",
          },
          {
            label: "Tài khoản đang khóa",
            value: summary.lockedCount,
            color: "#DC2626",
            bg: "rgba(239, 68, 68, 0.12)",
          },
        ].map((card) => (
          <div
            key={card.label}
            className="bg-white rounded-xl border p-4 flex items-center justify-between"
            style={{ borderColor: "var(--border)" }}
          >
            <div>
              <div
                className="text-xs"
                style={{ color: "var(--muted-foreground)" }}
              >
                {card.label}
              </div>
              <div
                className="text-2xl font-bold mt-1"
                style={{ color: "var(--foreground)" }}
              >
                {card.value}
              </div>
            </div>
            <div
              className="w-9 h-9 rounded-lg flex items-center justify-center text-xs font-bold"
              style={{ background: card.bg, color: card.color }}
            >
              <Users size={16} />
            </div>
          </div>
        ))}
      </div>

      {banner && (
        <div
          className={`flex items-center gap-2 px-4 py-2.5 rounded-xl border text-xs font-medium ${
            banner.type === "success"
              ? "bg-emerald-50 text-emerald-700 border-emerald-200"
              : "bg-red-50 text-red-700 border-red-200"
          }`}
        >
          {banner.type === "success" ? (
            <CheckCircle2 size={15} />
          ) : (
            <AlertCircle size={15} />
          )}
          <span>{banner.text}</span>
        </div>
      )}

      {/* Tabs */}
      <div
        className="flex flex-wrap gap-2 border-b pb-3"
        style={{ borderColor: "var(--border)" }}
      >
        {[
          { id: "users", label: "Gán vai trò người dùng", icon: Users },
          { id: "matrix", label: "Ma trận phân quyền RBAC", icon: ShieldCheck },
          { id: "jwt", label: "Phiên JWT & Refresh Token", icon: KeyRound },
        ].map(({ id, label, icon: Icon }) => {
          const active = activeTab === id;
          return (
            <button
              key={id}
              type="button"
              onClick={() => {
                setActiveTab(id);
                if (id === "jwt") setTokenSnapshot(readTokenSnapshot());
              }}
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg text-xs font-semibold transition-colors cursor-pointer"
              style={{
                background: active ? "var(--primary)" : "white",
                color: active ? "white" : "var(--foreground)",
                border: active ? "1px solid transparent" : "1px solid var(--border)",
              }}
            >
              <Icon size={14} />
              {label}
            </button>
          );
        })}
      </div>

      {/* Tab 1: Users & Role Assignment */}
      {activeTab === "users" && (
        <div className="flex flex-col gap-4">
          <div className="flex flex-wrap items-center gap-3">
            <div className="relative flex-1 min-w-[220px] max-w-sm">
              <Search
                size={14}
                className="absolute left-3 top-1/2 -translate-y-1/2"
                style={{ color: "var(--muted-foreground)" }}
              />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Tìm theo tên, tài khoản, email, SĐT..."
                className="w-full text-xs border rounded-lg pl-8 pr-3 py-2 bg-white outline-none"
                style={{ borderColor: "var(--border)" }}
              />
            </div>

            <select
              value={roleFilter}
              onChange={(e) => setRoleFilter(e.target.value)}
              className="text-xs border rounded-lg px-3 py-2 bg-white outline-none font-medium"
              style={{ borderColor: "var(--border)" }}
            >
              <option value="ALL">Tất cả vai trò</option>
              <option value="ADMIN">Quản trị viên (ADMIN)</option>
              <option value="QUAN_LY">Quản lý / POS (QUAN_LY)</option>
              <option value="KHACH_HANG">Khách hàng (KHACH_HANG)</option>
            </select>
          </div>

          <div
            className="bg-white rounded-xl border overflow-x-auto"
            style={{ borderColor: "var(--border)" }}
          >
            <table className="w-full text-xs">
              <thead style={{ background: "var(--secondary)" }}>
                <tr>
                  {[
                    "Tài khoản",
                    "Họ và tên",
                    "Liên hệ",
                    "Vai trò hiện tại",
                    "Gán vai trò",
                    "Trạng thái",
                    "Thao tác",
                  ].map((h) => (
                    <th
                      key={h}
                      className="px-4 py-3 text-left font-semibold whitespace-nowrap"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {loading ? (
                  <tr>
                    <td
                      colSpan={7}
                      className="px-4 py-8 text-center"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      Đang tải danh sách tài khoản...
                    </td>
                  </tr>
                ) : filteredUsers.length === 0 ? (
                  <tr>
                    <td
                      colSpan={7}
                      className="px-4 py-8 text-center"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      Không có tài khoản nào khớp bộ lọc.
                    </td>
                  </tr>
                ) : (
                  filteredUsers.map((u) => {
                    const isSelf = u.maNguoiDung === nguoiDung?.maNguoiDung;
                    const isBusy = busyUserId === u.maNguoiDung;
                    const meta = ROLE_META[u.vaiTro] || ROLE_META.KHACH_HANG;
                    const hoTen =
                      `${u.ho || ""} ${u.ten || ""}`.trim() || u.taiKhoan;

                    return (
                      <tr
                        key={u.maNguoiDung}
                        className="border-t hover:bg-[var(--secondary)]/60"
                        style={{ borderColor: "var(--border)" }}
                      >
                        <td className="px-4 py-3 font-semibold whitespace-nowrap">
                          <div className="flex items-center gap-1.5">
                            <span>{u.taiKhoan}</span>
                            {isSelf && (
                              <span className="px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px] font-bold">
                                Bạn
                              </span>
                            )}
                          </div>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap">{hoTen}</td>
                        <td
                          className="px-4 py-3"
                          style={{ color: "var(--muted-foreground)" }}
                        >
                          <div>{u.email || "—"}</div>
                          <div className="text-[11px]">{u.soDienThoai || "—"}</div>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap">
                          <span
                            className="px-2 py-0.5 rounded-full font-semibold"
                            style={{ background: meta.bg, color: meta.color }}
                          >
                            {meta.label}
                          </span>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap">
                          <select
                            value={u.vaiTro}
                            disabled={isSelf || isBusy}
                            onChange={(e) =>
                              handleRoleChange(u, e.target.value)
                            }
                            className="border rounded-lg px-2.5 py-1.5 bg-white text-xs font-medium disabled:opacity-50"
                            style={{ borderColor: "var(--border)" }}
                          >
                            <option value="ADMIN">ADMIN</option>
                            <option value="QUAN_LY">QUAN_LY</option>
                            <option value="KHACH_HANG">KHACH_HANG</option>
                          </select>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap">
                          <span
                            className="px-2 py-0.5 rounded font-medium"
                            style={{
                              background: u.trangThai
                                ? "var(--success-bg)"
                                : "var(--danger-bg)",
                              color: u.trangThai
                                ? "var(--success)"
                                : "var(--danger)",
                            }}
                          >
                            {u.trangThai ? "Hoạt động" : "Đang khóa"}
                          </span>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap">
                          <button
                            type="button"
                            disabled={isSelf || isBusy}
                            onClick={() => handleToggleStatus(u)}
                            className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border text-xs font-medium hover:bg-[var(--secondary)] disabled:opacity-40 cursor-pointer"
                            style={{ borderColor: "var(--border)" }}
                          >
                            {u.trangThai ? (
                              <>
                                <Lock size={12} />
                                Khóa
                              </>
                            ) : (
                              <>
                                <Unlock size={12} />
                                Mở khóa
                              </>
                            )}
                          </button>
                        </td>
                      </tr>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Tab 2: RBAC Matrix */}
      {activeTab === "matrix" && (
        <div className="flex flex-col gap-4">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
            {(matrix?.roles || []).map((role) => {
              const meta = ROLE_META[role.code] || ROLE_META.KHACH_HANG;
              return (
                <div
                  key={role.code}
                  className="bg-white rounded-xl border p-4"
                  style={{ borderColor: "var(--border)" }}
                >
                  <div className="flex items-center justify-between mb-2">
                    <span
                      className="px-2.5 py-0.5 rounded-full text-xs font-bold"
                      style={{ background: meta.bg, color: meta.color }}
                    >
                      {role.label}
                    </span>
                    <span
                      className="text-xs font-semibold"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      {role.userCount} tài khoản
                    </span>
                  </div>
                  <p
                    className="text-xs leading-relaxed"
                    style={{ color: "var(--muted-foreground)" }}
                  >
                    {role.description}
                  </p>
                  <div
                    className="mt-3 text-xs font-semibold"
                    style={{ color: "var(--foreground)" }}
                  >
                    {role.permissions?.length || 0} quyền được cấp
                  </div>
                </div>
              );
            })}
          </div>

          <div
            className="bg-white rounded-xl border overflow-x-auto"
            style={{ borderColor: "var(--border)" }}
          >
            <table className="w-full text-xs">
              <thead style={{ background: "var(--secondary)" }}>
                <tr>
                  <th
                    className="px-4 py-3 text-left font-semibold"
                    style={{ color: "var(--muted-foreground)" }}
                  >
                    Phân hệ / Quyền hạn
                  </th>
                  <th
                    className="px-4 py-3 text-left font-semibold"
                    style={{ color: "var(--muted-foreground)" }}
                  >
                    Mã quyền
                  </th>
                  {(matrix?.roles || []).map((r) => (
                    <th
                      key={r.code}
                      className="px-4 py-3 text-center font-semibold whitespace-nowrap"
                      style={{ color: "var(--muted-foreground)" }}
                    >
                      {r.label}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {permissionsByModule.map(([modName, perms]) =>
                  perms.map((perm, idx) => (
                    <tr
                      key={perm.code}
                      className="border-t"
                      style={{ borderColor: "var(--border)" }}
                    >
                      <td className="px-4 py-2.5">
                        {idx === 0 && (
                          <div
                            className="text-[10px] uppercase tracking-wider font-bold mb-0.5"
                            style={{ color: "var(--primary)" }}
                          >
                            {modName}
                          </div>
                        )}
                        <div className="font-semibold">{perm.label}</div>
                        <div
                          className="text-[11px]"
                          style={{ color: "var(--muted-foreground)" }}
                        >
                          {perm.description}
                        </div>
                      </td>
                      <td className="px-4 py-2.5 font-mono text-[11px]">
                        {perm.code}
                      </td>
                      {(matrix?.roles || []).map((r) => {
                        const granted = (r.permissions || []).includes(perm.code);
                        return (
                          <td key={r.code} className="px-4 py-2.5 text-center">
                            {granted ? (
                              <span className="inline-flex items-center justify-center w-6 h-6 rounded-full bg-emerald-100 text-emerald-700">
                                <Check size={13} />
                              </span>
                            ) : (
                              <span className="inline-flex items-center justify-center w-6 h-6 rounded-full bg-slate-100 text-slate-400">
                                <Minus size={12} />
                              </span>
                            )}
                          </td>
                        );
                      })}
                    </tr>
                  )),
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Tab 3: JWT Session & Refresh Token Security */}
      {activeTab === "jwt" && (
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
          <div
            className="bg-white rounded-xl border p-5 flex flex-col gap-3"
            style={{ borderColor: "var(--border)" }}
          >
            <div className="flex items-center justify-between">
              <h3 className="text-sm font-bold flex items-center gap-2">
                <KeyRound size={15} style={{ color: "var(--primary)" }} />
                Thông tin Access & Refresh Token hiện tại
              </h3>
              <span
                className={`px-2 py-0.5 rounded-full text-[11px] font-semibold ${
                  tokenSnapshot.hasAccessToken
                    ? "bg-emerald-50 text-emerald-700"
                    : "bg-red-50 text-red-700"
                }`}
              >
                {tokenSnapshot.hasAccessToken ? "Đang hoạt động" : "Thiếu token"}
              </span>
            </div>

            <div
              className="grid grid-cols-2 gap-2.5 text-xs p-3 rounded-lg"
              style={{ background: "var(--secondary)" }}
            >
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>Subject</div>
                <div className="font-semibold">
                  {tokenSnapshot.accessClaims?.sub || "—"}
                </div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>Vai trò</div>
                <div className="font-semibold">
                  {tokenSnapshot.accessClaims?.vaiTro || "—"}
                </div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Loại token / JTI
                </div>
                <div className="font-mono text-[11px] truncate">
                  {tokenSnapshot.accessClaims?.type || "ACCESS"} ·{" "}
                  {tokenSnapshot.accessClaims?.jti?.slice(0, 8) || "—"}
                </div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Access còn lại
                </div>
                <div className="font-semibold">
                  {tokenSnapshot.accessRemainingMin !== null
                    ? `~${tokenSnapshot.accessRemainingMin} phút`
                    : "—"}
                </div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Cấp lúc (iat)
                </div>
                <div>{formatEpoch(tokenSnapshot.accessClaims?.iat)}</div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Hết hạn (exp)
                </div>
                <div>{formatEpoch(tokenSnapshot.accessClaims?.exp)}</div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Refresh Token
                </div>
                <div className="font-semibold">
                  {tokenSnapshot.hasRefreshToken
                    ? `Có (${tokenSnapshot.refreshRemainingDays ?? "—"} ngày)`
                    : "Không có"}
                </div>
              </div>
              <div>
                <div style={{ color: "var(--muted-foreground)" }}>
                  Issuer
                </div>
                <div className="font-mono text-[11px]">
                  {tokenSnapshot.accessClaims?.iss || "—"}
                </div>
              </div>
            </div>

            <div className="flex flex-wrap items-center gap-2 pt-1">
              <button
                type="button"
                onClick={handleManualRefreshJwt}
                disabled={refreshingJwt || !tokenSnapshot.hasRefreshToken}
                className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg text-xs font-semibold text-white cursor-pointer disabled:opacity-50"
                style={{ background: "var(--primary)" }}
              >
                <RefreshCw
                  size={13}
                  className={refreshingJwt ? "animate-spin" : ""}
                />
                Làm mới Access Token ngay
              </button>

              {!confirmLogoutAll ? (
                <button
                  type="button"
                  onClick={() => setConfirmLogoutAll(true)}
                  className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg border text-xs font-semibold text-red-600 border-red-200 hover:bg-red-50 cursor-pointer"
                >
                  <LogOut size={13} />
                  Đăng xuất tất cả thiết bị
                </button>
              ) : (
                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={handleLogoutAll}
                    className="px-3 py-2 rounded-lg bg-red-600 text-white text-xs font-semibold hover:bg-red-700 cursor-pointer"
                  >
                    Xác nhận thu hồi tất cả
                  </button>
                  <button
                    type="button"
                    onClick={() => setConfirmLogoutAll(false)}
                    className="px-3 py-2 rounded-lg border text-xs font-medium cursor-pointer"
                    style={{ borderColor: "var(--border)" }}
                  >
                    Hủy
                  </button>
                </div>
              )}
            </div>
          </div>

          <div
            className="bg-white rounded-xl border p-5 flex flex-col gap-3"
            style={{ borderColor: "var(--border)" }}
          >
            <h3 className="text-sm font-bold flex items-center gap-2">
              <ShieldCheck size={15} style={{ color: "var(--primary)" }} />
              Quyền hiệu lực của phiên hiện tại ({permissions.length} quyền)
            </h3>
            <p className="text-xs" style={{ color: "var(--muted-foreground)" }}>
              Mỗi request API đều được `JwtFilter` xác thực Access Token, kiểm
              tra trạng thái tài khoản trực tiếp từ database và nạp danh sách
              quyền theo vai trò hiện hành.
            </p>
            <div className="flex flex-wrap gap-1.5">
              {permissions.map((perm) => (
                <span
                  key={perm}
                  className="px-2 py-1 rounded-md border text-[11px] font-mono"
                  style={{
                    borderColor: "var(--border)",
                    background: "var(--secondary)",
                  }}
                >
                  {perm}
                </span>
              ))}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default PhanQuyen;
