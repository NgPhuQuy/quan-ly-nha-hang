package com.npq.quanlynhahangapis.service;

import com.npq.quanlynhahangapis.entity.NguoiDung;
import com.npq.quanlynhahangapis.entity.enums.RbacPermission;
import com.npq.quanlynhahangapis.entity.enums.VaiTro;
import com.npq.quanlynhahangapis.repository.NguoiDungRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;

@Service
@RequiredArgsConstructor
public class RbacService {

    private final NguoiDungRepository nguoiDungRepository;

    private static final Map<VaiTro, List<RbacPermission>> ROLE_PERMISSIONS = Map.of(
            VaiTro.ADMIN, List.of(RbacPermission.values()),
            VaiTro.QUAN_LY, List.of(
                    RbacPermission.DASHBOARD_VIEW,
                    RbacPermission.REPORT_EXPORT,
                    RbacPermission.BRANCH_VIEW,
                    RbacPermission.TABLE_VIEW,
                    RbacPermission.TABLE_MANAGE,
                    RbacPermission.MENU_VIEW,
                    RbacPermission.MENU_MANAGE,
                    RbacPermission.BOOKING_VIEW_OWN,
                    RbacPermission.BOOKING_CREATE,
                    RbacPermission.BOOKING_VIEW_ALL,
                    RbacPermission.BOOKING_MANAGE,
                    RbacPermission.INVOICE_VIEW,
                    RbacPermission.INVOICE_MANAGE,
                    RbacPermission.SETTINGS_MANAGE
            ),
            VaiTro.KHACH_HANG, List.of(
                    RbacPermission.BRANCH_VIEW,
                    RbacPermission.MENU_VIEW,
                    RbacPermission.BOOKING_VIEW_OWN,
                    RbacPermission.BOOKING_CREATE
            )
    );

    public List<String> layDanhSachQuyen(VaiTro vaiTro) {
        if (vaiTro == null) return List.of();
        return ROLE_PERMISSIONS.getOrDefault(vaiTro, List.of())
                .stream()
                .map(Enum::name)
                .toList();
    }

    @Transactional(readOnly = true)
    public Map<String, Object> layMaTranPhanQuyen() {
        List<NguoiDung> users = nguoiDungRepository.findAll();

        Map<VaiTro, Long> countsByRole = new EnumMap<>(VaiTro.class);
        for (VaiTro vt : VaiTro.values()) {
            countsByRole.put(vt, users.stream().filter(u -> u.getVaiTro() == vt).count());
        }

        long activeUsers = users.stream().filter(u -> Boolean.TRUE.equals(u.getTrangThai())).count();
        long lockedUsers = users.size() - activeUsers;

        List<Map<String, Object>> roles = List.of(
                buildRoleEntry(
                        VaiTro.ADMIN,
                        "Quản trị viên",
                        "Toàn quyền điều hành hệ thống, chi nhánh, nhân sự, xóa hóa đơn và phân quyền RBAC.",
                        countsByRole.get(VaiTro.ADMIN)
                ),
                buildRoleEntry(
                        VaiTro.QUAN_LY,
                        "Quản lý / POS",
                        "Vận hành bán hàng POS, đặt lịch, bàn, thực đơn và xem báo cáo chi nhánh.",
                        countsByRole.get(VaiTro.QUAN_LY)
                ),
                buildRoleEntry(
                        VaiTro.KHACH_HANG,
                        "Khách hàng",
                        "Xem chi nhánh, thực đơn, đặt bàn trực tuyến và quản lý lịch đặt cá nhân.",
                        countsByRole.get(VaiTro.KHACH_HANG)
                )
        );

        List<Map<String, Object>> permissions = Arrays.stream(RbacPermission.values())
                .map(p -> {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("code", p.name());
                    m.put("module", p.getModule());
                    m.put("label", p.getLabel());
                    m.put("description", p.getDescription());
                    return m;
                })
                .toList();

        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("totalUsers", users.size());
        summary.put("activeUsers", activeUsers);
        summary.put("lockedUsers", lockedUsers);
        summary.put("adminCount", countsByRole.get(VaiTro.ADMIN));
        summary.put("quanLyCount", countsByRole.get(VaiTro.QUAN_LY));
        summary.put("khachHangCount", countsByRole.get(VaiTro.KHACH_HANG));

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("roles", roles);
        result.put("permissions", permissions);
        result.put("summary", summary);
        return result;
    }

    private Map<String, Object> buildRoleEntry(VaiTro vaiTro, String label, String description, long userCount) {
        Map<String, Object> entry = new LinkedHashMap<>();
        entry.put("code", vaiTro.name());
        entry.put("label", label);
        entry.put("description", description);
        entry.put("userCount", userCount);
        entry.put("permissions", layDanhSachQuyen(vaiTro));
        return entry;
    }
}
