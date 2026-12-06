import { useState } from "react";
import { Building2, Bell, Globe, CheckCircle2 } from "lucide-react";

const STORAGE_KEY = "qlnh_settings";

function readSavedSettings() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? JSON.parse(raw) : {};
  } catch {
    return {};
  }
}

function Settings({ chi_nhanh = [], selectedBranchId }) {
  const activeBranch =
    chi_nhanh.find((b) => String(b.maChiNhanh) === String(selectedBranchId)) ||
    chi_nhanh[0] ||
    null;

  const [savedValues, setSavedValues] = useState(readSavedSettings);
  const [draft, setDraft] = useState({});
  const [savedNotice, setSavedNotice] = useState(false);

  const getFieldValue = (key, fallback) => {
    if (draft[key] !== undefined) return draft[key];
    if (savedValues[key] !== undefined) return savedValues[key];
    return fallback;
  };

  const handleChange = (key, value) => {
    setSavedNotice(false);
    setDraft((prev) => ({ ...prev, [key]: value }));
  };

  const handleSave = (e) => {
    e.preventDefault();
    const next = {
      tenChiNhanh: getFieldValue(
        "tenChiNhanh",
        activeBranch?.tenChiNhanh || "L'DÉLICE",
      ),
      diaChi: getFieldValue("diaChi", activeBranch?.diaChi || ""),
      soDienThoai: getFieldValue(
        "soDienThoai",
        activeBranch?.soDienThoai || "",
      ),
      emailThongBao: getFieldValue("emailThongBao", "contact@ldelice.vn"),
      ngonNgu: getFieldValue("ngonNgu", "Tiếng Việt"),
      muiGio: getFieldValue("muiGio", "Asia/Ho_Chi_Minh (GMT+7)"),
    };
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
    } catch {
      // ignore storage errors
    }
    setSavedValues(next);
    setDraft({});
    setSavedNotice(true);
  };

  const sections = [
    {
      id: "branch",
      icon: Building2,
      title: "Thông tin chi nhánh",
      fields: [
        {
          key: "tenChiNhanh",
          label: "Tên chi nhánh",
          fallback: activeBranch?.tenChiNhanh || "L'DÉLICE",
        },
        {
          key: "diaChi",
          label: "Địa chỉ",
          fallback: activeBranch?.diaChi || "",
        },
        {
          key: "soDienThoai",
          label: "Số điện thoại",
          fallback: activeBranch?.soDienThoai || "",
        },
      ],
    },
    {
      id: "notifications",
      icon: Bell,
      title: "Thông báo",
      fields: [
        {
          key: "emailThongBao",
          label: "Email thông báo",
          fallback: "contact@ldelice.vn",
        },
      ],
    },
    {
      id: "locale",
      icon: Globe,
      title: "Ngôn ngữ & Múi giờ",
      fields: [
        {
          key: "ngonNgu",
          label: "Ngôn ngữ",
          fallback: "Tiếng Việt",
        },
        {
          key: "muiGio",
          label: "Múi giờ",
          fallback: "Asia/Ho_Chi_Minh (GMT+7)",
        },
      ],
    },
  ];

  return (
    <form onSubmit={handleSave} className="p-5 flex flex-col gap-4 max-w-3xl">
      <div className="flex items-center justify-between gap-3">
        <div>
          <h2
            className="text-base font-bold"
            style={{ color: "var(--foreground)" }}
          >
            Cài đặt
          </h2>
          <p
            className="text-xs mt-0.5"
            style={{ color: "var(--muted-foreground)" }}
          >
            Quản lý tùy chọn hệ thống
          </p>
        </div>
        {savedNotice && (
          <div className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-emerald-50 text-emerald-700 border border-emerald-200 text-xs font-medium">
            <CheckCircle2 size={14} />
            <span>Đã lưu thay đổi</span>
          </div>
        )}
      </div>

      {sections.map(({ id, icon: Icon, title, fields }) => (
        <div
          key={id}
          className="bg-white rounded-xl border p-5"
          style={{ borderColor: "var(--border)" }}
        >
          <div className="flex items-center gap-2.5 mb-4">
            <div
              className="w-8 h-8 rounded-lg flex items-center justify-center"
              style={{ background: "var(--primary-light)" }}
            >
              <Icon size={15} style={{ color: "var(--primary)" }} />
            </div>
            <span
              className="text-sm font-semibold"
              style={{ color: "var(--foreground)" }}
            >
              {title}
            </span>
          </div>
          <div className="flex flex-col gap-3">
            {fields.map((f) => (
              <div key={f.key}>
                <label
                  className="block text-xs font-medium mb-1"
                  style={{ color: "var(--muted-foreground)" }}
                >
                  {f.label}
                </label>
                <input
                  value={getFieldValue(f.key, f.fallback)}
                  onChange={(e) => handleChange(f.key, e.target.value)}
                  className="w-full text-sm border rounded-lg px-3 py-2 outline-none focus:ring-2 bg-white"
                  style={{ borderColor: "var(--border)" }}
                />
              </div>
            ))}
          </div>
        </div>
      ))}

      <div>
        <button
          type="submit"
          className="px-4 py-2 rounded-lg text-sm font-semibold hover:opacity-90 cursor-pointer"
          style={{ background: "var(--primary)", color: "white" }}
        >
          Lưu thay đổi
        </button>
      </div>
    </form>
  );
}

export { Settings as default };
