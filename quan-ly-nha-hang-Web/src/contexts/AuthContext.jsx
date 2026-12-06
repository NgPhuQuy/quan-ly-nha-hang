import { createContext, useContext, useState, useEffect, useCallback, useMemo } from "react";
import {
  layToken,
  layRefreshToken,
  lamMoiToken,
  dangXuat as authDangXuat,
  dangXuatTatCa as authDangXuatTatCa,
} from "../services/xacThuc.service";
import { thongTinCuaToi } from "../services/nguoiDung.service";
import { getUserPermissions, hasPermission as checkPermission } from "../utils/rbac";

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [nguoiDung, setNguoiDung] = useState(null);
  const [loading, setLoading] = useState(true);

  const taiThongTinNguoiDung = useCallback(async () => {
    if (!layToken() && layRefreshToken()) {
      try {
        await lamMoiToken();
      } catch {
        // Refresh thất bại -> xóa phiên ở interceptor
      }
    }
    if (layToken()) {
      try {
        const duLieu = await thongTinCuaToi();
        setNguoiDung(duLieu);
      } catch {
        setNguoiDung(null);
      }
    } else {
      setNguoiDung(null);
    }
    setLoading(false);
  }, []);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      if (!layToken() && layRefreshToken()) {
        try {
          await lamMoiToken();
        } catch {
          // ignore
        }
      }
      if (cancelled) return;
      if (layToken()) {
        try {
          const duLieu = await thongTinCuaToi();
          if (!cancelled) setNguoiDung(duLieu);
        } catch {
          if (!cancelled) setNguoiDung(null);
        }
      } else {
        setNguoiDung(null);
      }
      if (!cancelled) setLoading(false);
    })();

    const handleSessionExpired = () => {
      setNguoiDung(null);
    };
    window.addEventListener("auth:session-expired", handleSessionExpired);
    return () => {
      cancelled = true;
      window.removeEventListener("auth:session-expired", handleSessionExpired);
    };
  }, []);

  const dangXuat = useCallback(async () => {
    try {
      await authDangXuat();
    } catch {
      // bỏ qua lỗi mạng khi đăng xuất
    }
    setNguoiDung(null);
  }, []);

  const dangXuatTatCa = useCallback(async () => {
    try {
      await authDangXuatTatCa();
    } catch {
      // ignore
    }
    setNguoiDung(null);
  }, []);

  const permissions = useMemo(() => getUserPermissions(nguoiDung), [nguoiDung]);

  const hasPermission = useCallback(
    (permission) => checkPermission(nguoiDung, permission),
    [nguoiDung],
  );

  return (
    <AuthContext.Provider
      value={{
        nguoiDung,
        setNguoiDung,
        loading,
        isAuth: !!nguoiDung,
        permissions,
        hasPermission,
        dangXuat,
        dangXuatTatCa,
        taiThongTinNguoiDung,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

// This context file intentionally exports its consumer hook alongside the provider.
// eslint-disable-next-line react-refresh/only-export-components
export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error("useAuth must be used within an AuthProvider");
  }
  return context;
};
