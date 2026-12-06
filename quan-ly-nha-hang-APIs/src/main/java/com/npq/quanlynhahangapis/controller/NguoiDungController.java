package com.npq.quanlynhahangapis.controller;

import com.npq.quanlynhahangapis.dto.request.DangNhapRequest;
import com.npq.quanlynhahangapis.dto.request.DoiVaiTroRequest;
import com.npq.quanlynhahangapis.dto.request.NguoiDungRequest;
import com.npq.quanlynhahangapis.dto.request.RefreshTokenRequest;
import com.npq.quanlynhahangapis.dto.response.NguoiDungResponse;
import com.npq.quanlynhahangapis.service.NguoiDungService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RequiredArgsConstructor
@RestController
public class NguoiDungController {

    private final NguoiDungService nguoiDungService;

    @PostMapping("/users")
    public ResponseEntity<?> dangKy(@RequestBody @Valid NguoiDungRequest dto) {
        return ResponseEntity.status(HttpStatus.CREATED).body(nguoiDungService.dangKy(dto));
    }

    @PostMapping("/auth/login")
    public ResponseEntity<?> dangNhap(@RequestBody @Valid DangNhapRequest dto) {
        return ResponseEntity.ok(nguoiDungService.dangNhap(dto));
    }

    @PostMapping("/auth/refresh")
    public ResponseEntity<?> lamMoiToken(@RequestBody @Valid RefreshTokenRequest dto) {
        return ResponseEntity.ok(nguoiDungService.lamMoiToken(dto.refreshToken()));
    }

    @GetMapping("/auth/me")
    public ResponseEntity<?> layThongTinMe(@AuthenticationPrincipal Integer maNguoiDung) {
        return ResponseEntity.ok(nguoiDungService.chiTietNguoiDung(maNguoiDung));
    }

    @PostMapping("/auth/logout")
    public ResponseEntity<?> dangXuat(
            @RequestBody(required = false) Map<String, String> body,
            @AuthenticationPrincipal Integer maNguoiDung
    ) {
        String refreshToken = body != null ? body.get("refreshToken") : null;
        nguoiDungService.dangXuat(refreshToken, maNguoiDung);
        SecurityContextHolder.clearContext();
        return ResponseEntity.ok(Map.of("message", "Đăng xuất thành công!"));
    }

    @PostMapping("/auth/logout-all")
    public ResponseEntity<?> dangXuatTatCa(@AuthenticationPrincipal Integer maNguoiDung) {
        nguoiDungService.dangXuatTatCa(maNguoiDung);
        SecurityContextHolder.clearContext();
        return ResponseEntity.ok(Map.of("message", "Đã thu hồi tất cả phiên đăng nhập!"));
    }

    @GetMapping("/users")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<List<NguoiDungResponse>> layDSNguoiDung() {
        return ResponseEntity.ok(nguoiDungService.layDSNguoiDung());
    }

    @GetMapping("/users/{maNguoiDung}")
    @PreAuthorize("hasRole('ADMIN') or #maNguoiDung == authentication.principal")
    public ResponseEntity<?> chiTietNguoiDung(@PathVariable Integer maNguoiDung) {
        return ResponseEntity.ok(nguoiDungService.chiTietNguoiDung(maNguoiDung));
    }

    @PatchMapping("/users/{maNguoiDung}/trang-thai")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<?> doiTrangThaiNguoiDung(
            @PathVariable Integer maNguoiDung,
            @AuthenticationPrincipal Integer currentAdminId
    ) {
        return ResponseEntity.ok(nguoiDungService.doiTrangThaiNguoiDung(maNguoiDung, currentAdminId));
    }

    @PatchMapping("/users/{maNguoiDung}/vai-tro")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<?> doiVaiTroNguoiDung(
            @PathVariable Integer maNguoiDung,
            @RequestBody @Valid DoiVaiTroRequest dto,
            @AuthenticationPrincipal Integer currentAdminId
    ) {
        return ResponseEntity.ok(nguoiDungService.doiVaiTroNguoiDung(maNguoiDung, dto.vaiTro(), currentAdminId));
    }

    @PostMapping("/users/quan-ly")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<?> taoQuanLy(@RequestBody @Valid NguoiDungRequest quanly) {
        return ResponseEntity.status(HttpStatus.CREATED).body(nguoiDungService.taoQuanLy(quanly));
    }
}
