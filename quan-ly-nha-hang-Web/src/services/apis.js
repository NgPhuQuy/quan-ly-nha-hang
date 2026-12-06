import axios from "axios";
import cookies from "react-cookies";

const BASE_URL = import.meta.env.VITE_BASE_URL || "http://localhost:8080/api";

const apis = axios.create({
  baseURL: BASE_URL,
});

let refreshPromise = null;

export const layToken = () => cookies.load("token");
export const layRefreshToken = () => cookies.load("refreshToken");

export const luuTokens = (accessToken, refreshToken) => {
  if (accessToken) {
    cookies.save("token", accessToken, { path: "/", sameSite: "lax" });
  }
  if (refreshToken) {
    cookies.save("refreshToken", refreshToken, { path: "/", sameSite: "lax" });
  }
};

export const xoaTokens = () => {
  cookies.remove("token", { path: "/" });
  cookies.remove("refreshToken", { path: "/" });
};

export const thucHienLamMoiToken = async () => {
  const refreshToken = layRefreshToken();
  if (!refreshToken) {
    throw new Error("Không có refresh token");
  }
  if (!refreshPromise) {
    refreshPromise = axios
      .post(`${BASE_URL}/auth/refresh`, { refreshToken })
      .then((res) => {
        const data = res.data || {};
        const newAccess = data.accessToken || data.token;
        const newRefresh = data.refreshToken;
        if (!newAccess) {
          throw new Error("Không nhận được access token mới");
        }
        luuTokens(newAccess, newRefresh);
        return data;
      })
      .finally(() => {
        refreshPromise = null;
      });
  }
  return refreshPromise;
};

apis.interceptors.request.use(
  (config) => {
    const token = layToken();
    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }
    return config;
  },
  (error) => Promise.reject(error),
);

apis.interceptors.response.use(
  (response) => response,
  async (error) => {
    const originalRequest = error.config;
    const status = error.response?.status;
    const requestUrl = originalRequest?.url || "";

    const isAuthPublicCall =
      requestUrl.includes("/auth/login") ||
      requestUrl.includes("/auth/refresh") ||
      requestUrl.includes("/auth/logout");

    if (
      status === 401 &&
      originalRequest &&
      !originalRequest._retry &&
      !isAuthPublicCall &&
      layRefreshToken()
    ) {
      originalRequest._retry = true;
      try {
        const refreshed = await thucHienLamMoiToken();
        const newAccess = refreshed.accessToken || refreshed.token;
        originalRequest.headers.Authorization = `Bearer ${newAccess}`;
        return apis(originalRequest);
      } catch (refreshError) {
        xoaTokens();
        if (typeof window !== "undefined") {
          window.dispatchEvent(new Event("auth:session-expired"));
        }
        return Promise.reject(refreshError);
      }
    }

    if (status === 401 && !isAuthPublicCall) {
      xoaTokens();
      if (typeof window !== "undefined") {
        window.dispatchEvent(new Event("auth:session-expired"));
      }
    }

    return Promise.reject(error);
  },
);

export const authApis = () => apis;

export const endpoints = {
  dang_nhap: "/auth/login",
  lam_moi_token: "/auth/refresh",
  dang_xuat: "/auth/logout",
  dang_xuat_tat_ca: "/auth/logout-all",
  thong_tin_cua_toi: "/auth/me",
  dang_ky: "/users",
  users: "/users",
  tao_quan_ly: "/users/quan-ly",
  chi_tiet_nguoi_dung: (maNguoiDung) => `/users/${maNguoiDung}`,
  doi_trang_thai_nguoi_dung: (maNguoiDung) => `/users/${maNguoiDung}/trang-thai`,
  doi_vai_tro_nguoi_dung: (maNguoiDung) => `/users/${maNguoiDung}/vai-tro`,
  rbac_matrix: "/rbac/matrix",

  chi_nhanh: "/chi-nhanh",
  chi_nhanh_public: "/chi-nhanh/public",
  chi_tiet_chi_nhanh: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}`,
  cap_nhat_chi_nhanh: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}`,
  doi_trang_thai_chi_nhanh: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/trang-thai`,

  ban: "/ban",
  chi_tiet_ban: (maBan) => `/ban/${maBan}`,
  cap_nhat_ban: (maBan) => `/ban/${maBan}`,
  doi_trang_thai_ban: (maBan) => `/ban/${maBan}/trang-thai`,
  danh_sach_ban_chi_nhanh: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/ban`,

  // Thực đơn & Món ăn
  mat_hang: "/mat-hang",
  chi_tiet_mat_hang: (maMatHang) => `/mat-hang/${maMatHang}`,
  cap_nhat_mat_hang: (maMatHang) => `/mat-hang/${maMatHang}`,
  xoa_mat_hang: (maMatHang) => `/mat-hang/${maMatHang}`,
  mat_hang_theo_chi_nhanh: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/mat-hang`,
  mon_an: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/mon-an`,
  thuc_uong: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/thuc-uong`,
  dich_vu: (maChiNhanh) => `/chi-nhanh/${maChiNhanh}/dich-vu`,

  // Đặt lịch
  dat_lich: "/dat-lich",
  chi_tiet_dat_lich: (maDatLich) => `/dat-lich/${maDatLich}`,
  cap_nhat_dat_lich: (maDatLich) => `/dat-lich/${maDatLich}`,
  danh_sach_dat_lich_cua_toi: "/dat-lich/me",
  huy_dat_lich: (maDatLich) => `/dat-lich/${maDatLich}/huy`,
  cap_nhat_trang_thai_dat_lich: (maDatLich) => `/dat-lich/${maDatLich}/trang-thai`,
  xoa_dat_lich: (maDatLich) => `/dat-lich/${maDatLich}`,
  khung_gio: (maChiNhanh, ngay) => `/dat-lich/khung-gio?maChiNhanh=${maChiNhanh}&ngay=${ngay}`,

  // Hóa đơn & POS
  hoa_don: "/hoa-don",
  chi_tiet_hoa_don: (maHoaDon) => `/hoa-don/${maHoaDon}`,
  thanh_toan_hoa_don: (maHoaDon) => `/hoa-don/${maHoaDon}/thanh-toan`,
  huy_hoa_don: (maHoaDon) => `/hoa-don/${maHoaDon}/huy`,
  xoa_hoa_don: (maHoaDon) => `/hoa-don/${maHoaDon}`,

  // Báo cáo & Dashboard
  thong_ke_dashboard: "/thong-ke/dashboard",
  thong_ke: "/thong-ke/theo-ngay",
  thong_ke_theo_ngay: (ngay) => `/thong-ke/theo-ngay?ngay=${ngay}`,
  thong_ke_theo_khoan: (maChiNhanh, tuNgay, denNgay) =>
    `/thong-ke/khoang?maChiNhanh=${maChiNhanh}&tuNgay=${tuNgay}&denNgay=${denNgay}`,
  thong_ke_theo_chi_nhanh: "/thong-ke/theo-chi-nhanh",
  thong_ke_theo_nguon: "/thong-ke/theo-nguon",
};

export default apis;
