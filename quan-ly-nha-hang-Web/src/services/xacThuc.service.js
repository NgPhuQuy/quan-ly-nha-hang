import apis, {
  endpoints,
  layToken,
  layRefreshToken,
  luuTokens,
  xoaTokens,
  thucHienLamMoiToken,
} from "./apis";

export { layToken, layRefreshToken, luuTokens, xoaTokens };

export const lamMoiToken = async () => {
  return thucHienLamMoiToken();
};

export const dangNhap = async (taiKhoan, matKhau) => {
  const res = await apis.post(endpoints.dang_nhap, { taiKhoan, matKhau });
  const data = res.data || {};
  const accessToken = data.accessToken || data.token;
  const refreshToken = data.refreshToken;
  luuTokens(accessToken, refreshToken);
  return data;
};

export const dangKy = async (duLieu) => {
  const res = await apis.post(endpoints.dang_ky, duLieu);
  return res.data;
};

export const dangXuat = async () => {
  const refreshToken = layRefreshToken();
  try {
    const res = await apis.post(endpoints.dang_xuat, { refreshToken });
    return res.data;
  } finally {
    xoaTokens();
  }
};

export const dangXuatTatCa = async () => {
  try {
    const res = await apis.post(endpoints.dang_xuat_tat_ca);
    return res.data;
  } finally {
    xoaTokens();
  }
};

export const isDaDangNhap = () => {
  return Boolean(layToken() || layRefreshToken());
};

export const giaiMaJwt = (token) => {
  if (!token || typeof token !== "string") return null;
  try {
    const parts = token.split(".");
    if (parts.length !== 3) return null;
    const base64Url = parts[1];
    const base64 = base64Url.replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(base64.length + ((4 - (base64.length % 4)) % 4), "=");
    const jsonStr = decodeURIComponent(
      atob(padded)
        .split("")
        .map((c) => `%${(`00${c.charCodeAt(0).toString(16)}`).slice(-2)}`)
        .join(""),
    );
    return JSON.parse(jsonStr);
  } catch {
    return null;
  }
};
