import apis, { endpoints } from "./apis";

export const layDashboardTongHop = async ({
  maChiNhanh,
  tuNgay,
  denNgay,
} = {}) => {
  const params = {};
  if (maChiNhanh) params.maChiNhanh = maChiNhanh;
  if (tuNgay) params.tuNgay = tuNgay;
  if (denNgay) params.denNgay = denNgay;
  const res = await apis.get(endpoints.thong_ke_dashboard, { params });
  return res.data;
};

export const layDashboardOverview = async (maChiNhanh) => {
  try {
    const params = maChiNhanh ? { maChiNhanh } : {};
    const res = await apis.get(endpoints.thong_ke, { params });
    return res.data;
  } catch (error) {
    console.warn("Could not fetch dashboard overview from API:", error);
    return null;
  }
};

export const layDoanhThuTheoNgay = async (maChiNhanh) => {
  try {
    const params = maChiNhanh ? { maChiNhanh } : {};
    const res = await apis.get(endpoints.thong_ke, { params });
    return res.data || [];
  } catch (error) {
    console.warn("Could not fetch revenue by day from API:", error);
    return [];
  }
};

export const layDoanhThuTheoChiNhanh = async () => {
  try {
    const res = await apis.get(endpoints.thong_ke_theo_chi_nhanh);
    return res.data || [];
  } catch (error) {
    console.warn("Could not fetch revenue by branch from API:", error);
    return [];
  }
};

export const layDoanhThuTheoNguon = async (maChiNhanh) => {
  try {
    const params = maChiNhanh ? { maChiNhanh } : {};
    const res = await apis.get(endpoints.thong_ke_theo_nguon, { params });
    return res.data || [];
  } catch (error) {
    console.warn("Could not fetch revenue by source from API:", error);
    return [];
  }
};
