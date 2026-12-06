import { lazy, Suspense, useEffect, useState } from "react";

const TrangChu = lazy(() => import("../pages/landing/TrangChu"));
const TrangDatBan = lazy(() => import("../pages/landing/TrangDatBan"));
const TrangDatLichCuaToi = lazy(() => import("../pages/landing/TrangDatLichCuaToi"));
const TrangTraCuu = lazy(() => import("../pages/landing/TrangTraCuu"));
const TrangXacThuc = lazy(() => import("../pages/landing/TrangXacThuc"));
const TrangKhongCoQuyen = lazy(() => import("../pages/landing/TrangKhongCoQuyen"));
const QuanLyApp = lazy(() => import("./QuanLyApp"));

import { useAuth } from "../contexts/AuthContext";

const layDuongDan = () =>
  window.location.pathname.replace(/^\/+|\/+$/g, "") || "home";

function DangTai() {
  return <div style={{ minHeight: "100vh" }} aria-busy="true" />;
}

function Router() {
  const [manHinh, setManHinh] = useState(layDuongDan);
  const [redirectSauDangNhap, setRedirectSauDangNhap] = useState("");

  const { isAuth, loading: authLoading } = useAuth();

  const laTrangCanDangNhap = (path) =>
    path === "booking" ||
    path === "my-bookings" ||
    path === "lich-dat-cua-toi" ||
    path === "dat-lich-cua-toi";

  const dieuHuong = (manHinhMoi) => {
    if (laTrangCanDangNhap(manHinhMoi) && !authLoading && !isAuth) {
      setRedirectSauDangNhap(manHinhMoi);
      window.history.pushState({}, "", "/login");
      setManHinh("login");
      window.scrollTo(0, 0);
      return;
    }

    window.history.pushState(
      {},
      "",
      manHinhMoi === "home" ? "/" : `/${manHinhMoi}`,
    );
    setManHinh(manHinhMoi);
    window.scrollTo(0, 0);
  };

  useEffect(() => {
    const khiThayDoiLichSu = () => {
      const duongDanMoi = layDuongDan();
      if (laTrangCanDangNhap(duongDanMoi) && !authLoading && !isAuth) {
        setRedirectSauDangNhap(duongDanMoi);
        window.history.pushState({}, "", "/login");
        setManHinh("login");
      } else {
        setManHinh(duongDanMoi);
      }
    };
    window.addEventListener("popstate", khiThayDoiLichSu);
    return () => window.removeEventListener("popstate", khiThayDoiLichSu);
  }, [isAuth, authLoading]);

  const laXacThuc =
    manHinh === "auth" ||
    manHinh === "login" ||
    manHinh === "register" ||
    manHinh === "dang-nhap" ||
    manHinh === "dang-ky";

  const laKhongCoQuyen = manHinh === "403" || manHinh === "forbidden";
  const laQuanLy = manHinh.startsWith("admin") || manHinh.startsWith("pos");
  const khuVuc = manHinh.startsWith("admin") ? "admin" : "pos";
  const laLichDatCuaToi =
    manHinh === "my-bookings" ||
    manHinh === "lich-dat-cua-toi" ||
    manHinh === "dat-lich-cua-toi";
  const laTraCuu = manHinh === "tra-cuu" || manHinh === "lookup";
  const canDangNhap = laTrangCanDangNhap(manHinh);

  const noiDung = canDangNhap && authLoading ? (
    <DangTai />
  ) : canDangNhap && !isAuth ? (
    <TrangXacThuc
      defaultTab="login"
      onDangNhapThanhCong={() => {
        const target = redirectSauDangNhap || manHinh;
        setRedirectSauDangNhap("");
        dieuHuong(target);
      }}
      onQuayVeTrangChu={() => dieuHuong("home")}
    />
  ) : laKhongCoQuyen ? (
    <TrangKhongCoQuyen
      onQuayVeTrangChu={() => dieuHuong("home")}
      onDangNhapKhac={() => dieuHuong("login")}
    />
  ) : laXacThuc ? (
    <TrangXacThuc
      defaultTab={
        manHinh === "register" || manHinh === "dang-ky" ? "register" : "login"
      }
      onDangNhapThanhCong={() => {
        const target = redirectSauDangNhap || "home";
        setRedirectSauDangNhap("");
        dieuHuong(target);
      }}
      onQuayVeTrangChu={() => dieuHuong("home")}
    />
  ) : laQuanLy ? (
    <QuanLyApp
      initialPage={(manHinh.split("/")[1] || "tong_quan").replace(/-/g, "_")}
      khuVuc={khuVuc}
      onNavigate={(trangMoi) => dieuHuong(`${khuVuc}/${trangMoi}`)}
      onQuayVeTrangChu={() => dieuHuong("home")}
      onDangNhapKhac={() => dieuHuong("login")}
    />
  ) : manHinh === "booking" ? (
    <TrangDatBan onQuayLai={() => dieuHuong("home")} />
  ) : laLichDatCuaToi ? (
    <TrangDatLichCuaToi
      onQuayLai={() => dieuHuong("home")}
      onDatBan={() => dieuHuong("booking")}
    />
  ) : laTraCuu ? (
    <TrangTraCuu onQuayLai={() => dieuHuong("home")} />
  ) : manHinh === "home" ? (
    <TrangChu
      onDatBan={() => dieuHuong("booking")}
      onDangNhap={() => dieuHuong("login")}
      onDangKy={() => dieuHuong("register")}
      onLichDatCuaToi={() => dieuHuong("my-bookings")}
      onVaoQuanTri={(target = "admin") => dieuHuong(target)}
    />
  ) : (
    <div className="min-h-screen flex items-center justify-center bg-[#0c0905] text-amber-100 px-4">
      <div className="max-w-md w-full rounded-2xl border border-amber-500/30 bg-[#18110a] p-8 text-center">
        <p className="text-xs uppercase tracking-widest text-amber-400 font-semibold mb-2">
          Lỗi 404
        </p>
        <h1 className="font-serif text-2xl font-bold mb-2">
          Không tìm thấy trang
        </h1>
        <p className="text-sm text-amber-200/70 mb-6">
          Đường dẫn <code className="text-amber-300">/{manHinh}</code> không tồn tại hoặc đã được thay đổi.
        </p>
        <button
          type="button"
          onClick={() => dieuHuong("home")}
          className="btn-primary px-6 py-2.5 rounded-xl text-sm font-semibold cursor-pointer"
        >
          Về trang chủ
        </button>
      </div>
    </div>
  );

  return <Suspense fallback={<DangTai />}>{noiDung}</Suspense>;
}

export default Router;
