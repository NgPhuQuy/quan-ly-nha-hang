export const ROLE_META = {
  ADMIN: {
    code: "ADMIN",
    label: "Quản trị viên",
    shortLabel: "Admin",
    description: "Toàn quyền hệ thống, chi nhánh, nhân sự và phân quyền RBAC.",
    bg: "rgba(139, 92, 246, 0.12)",
    color: "#7C3AED",
  },
  QUAN_LY: {
    code: "QUAN_LY",
    label: "Quản lý / POS",
    shortLabel: "Quản lý",
    description: "Vận hành quầy POS, đặt lịch, sơ đồ bàn, thực đơn và báo cáo.",
    bg: "rgba(212, 150, 43, 0.14)",
    color: "#B45309",
  },
  KHACH_HANG: {
    code: "KHACH_HANG",
    label: "Khách hàng",
    shortLabel: "Khách hàng",
    description: "Đặt bàn trực tuyến, xem thực đơn và quản lý lịch đặt cá nhân.",
    bg: "rgba(16, 185, 129, 0.12)",
    color: "#059669",
  },
};

export const DEFAULT_ROLE_PERMISSIONS = {
  ADMIN: [
    "DASHBOARD_VIEW",
    "REPORT_EXPORT",
    "BRANCH_VIEW",
    "BRANCH_MANAGE",
    "TABLE_VIEW",
    "TABLE_MANAGE",
    "MENU_VIEW",
    "MENU_MANAGE",
    "BOOKING_VIEW_OWN",
    "BOOKING_CREATE",
    "BOOKING_VIEW_ALL",
    "BOOKING_MANAGE",
    "INVOICE_VIEW",
    "INVOICE_MANAGE",
    "INVOICE_DELETE",
    "USER_VIEW",
    "USER_MANAGE",
    "RBAC_MANAGE",
    "SETTINGS_MANAGE",
  ],
  QUAN_LY: [
    "DASHBOARD_VIEW",
    "REPORT_EXPORT",
    "BRANCH_VIEW",
    "TABLE_VIEW",
    "TABLE_MANAGE",
    "MENU_VIEW",
    "MENU_MANAGE",
    "BOOKING_VIEW_OWN",
    "BOOKING_CREATE",
    "BOOKING_VIEW_ALL",
    "BOOKING_MANAGE",
    "INVOICE_VIEW",
    "INVOICE_MANAGE",
    "SETTINGS_MANAGE",
  ],
  KHACH_HANG: [
    "BRANCH_VIEW",
    "MENU_VIEW",
    "BOOKING_VIEW_OWN",
    "BOOKING_CREATE",
  ],
};

export const PAGE_PERMISSION_MAP = {
  tong_quan: "DASHBOARD_VIEW",
  bao_cao: "DASHBOARD_VIEW",
  chi_nhanh: "BRANCH_MANAGE",
  tai_khoan: "USER_MANAGE",
  khach_hang: "USER_VIEW",
  phan_quyen: "RBAC_MANAGE",
  mon_an: "MENU_VIEW",
  ban: "TABLE_VIEW",
  hoa_don: "INVOICE_VIEW",
  tao_hoa_don: "INVOICE_MANAGE",
  chi_tiet_hoa_don: "INVOICE_VIEW",
  dat_lich: "BOOKING_VIEW_ALL",
  cai_dat: "SETTINGS_MANAGE",
};

export const getUserPermissions = (user) => {
  if (!user) return [];
  if (Array.isArray(user.permissions) && user.permissions.length > 0) {
    return user.permissions;
  }
  return DEFAULT_ROLE_PERMISSIONS[user.vaiTro] || [];
};

export const hasPermission = (user, permission) => {
  if (!user || !permission) return false;
  if (user.vaiTro === "ADMIN") return true;
  return getUserPermissions(user).includes(permission);
};

export const canAccessPage = (user, pageId) => {
  const required = PAGE_PERMISSION_MAP[pageId];
  if (!required) return false;
  return hasPermission(user, required);
};

export const getRoleLabel = (vaiTro) => {
  return ROLE_META[vaiTro]?.label || vaiTro || "Thành viên";
};
