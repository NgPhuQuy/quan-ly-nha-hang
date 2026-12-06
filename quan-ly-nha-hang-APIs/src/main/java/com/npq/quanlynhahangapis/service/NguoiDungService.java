package com.npq.quanlynhahangapis.service;

import com.npq.quanlynhahangapis.dto.request.DangNhapRequest;
import com.npq.quanlynhahangapis.dto.request.NguoiDungRequest;
import com.npq.quanlynhahangapis.dto.response.DangNhapResponse;
import com.npq.quanlynhahangapis.dto.response.NguoiDungResponse;
import com.npq.quanlynhahangapis.entity.NguoiDung;
import com.npq.quanlynhahangapis.entity.RefreshToken;
import com.npq.quanlynhahangapis.entity.enums.VaiTro;
import com.npq.quanlynhahangapis.exception.AppException;
import com.npq.quanlynhahangapis.exception.ErrorCode;
import com.npq.quanlynhahangapis.repository.NguoiDungRepository;
import com.npq.quanlynhahangapis.repository.RefreshTokenRepository;
import com.npq.quanlynhahangapis.utils.JwtUtil;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.Objects;

@Service
@RequiredArgsConstructor
public class NguoiDungService {
    private final PasswordEncoder passwordEncoder;
    private final NguoiDungRepository nguoiDungRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final RbacService rbacService;
    private final JwtUtil jwtUtil;

    public NguoiDung layNguoiDungTheoId(int maNguoiDung) {
        return nguoiDungRepository.findById(maNguoiDung)
                .orElseThrow(() -> new AppException(ErrorCode.USER_NOT_FOUND));
    }

    private NguoiDung layNguoiDungTheoTaiKhoan(String taiKhoan) {
        return nguoiDungRepository.findByTaiKhoan(taiKhoan)
                .orElseThrow(() -> new AppException(ErrorCode.USER_NOT_FOUND));
    }

    public List<NguoiDungResponse> layDSNguoiDung() {
        return nguoiDungRepository.findAll().stream()
                .map(this::chuyenSangDto)
                .toList();
    }

    public NguoiDungResponse chiTietNguoiDung(int maNguoiDung) {
        NguoiDung nguoiDung = layNguoiDungTheoId(maNguoiDung);
        return chuyenSangDto(nguoiDung);
    }

    @Transactional
    public NguoiDungResponse dangKy(NguoiDungRequest request) {
        NguoiDung nguoiDung = taoNguoiDung(request);
        return chuyenSangDto(nguoiDung);
    }

    @Transactional
    public NguoiDungResponse taoQuanLy(NguoiDungRequest request) {
        NguoiDung ql = taoNguoiDung(request);
        ql.setVaiTro(VaiTro.QUAN_LY);
        return chuyenSangDto(nguoiDungRepository.save(ql));
    }

    public NguoiDung taoNguoiDung(NguoiDungRequest request) {
        if (nguoiDungRepository.existsByTaiKhoan(request.taiKhoan()))
            throw new AppException(ErrorCode.USER_EXISTED);

        if (nguoiDungRepository.existsByEmail(request.email()))
            throw new AppException(ErrorCode.EMAIL_EXISTED);

        if (nguoiDungRepository.existsBySoDienThoai(request.soDienThoai()))
            throw new AppException(ErrorCode.PHONE_EXISTED);

        NguoiDung nguoiDung = NguoiDung.builder()
                .taiKhoan(request.taiKhoan())
                .matKhau(passwordEncoder.encode(request.matKhau()))
                .ho(request.ho())
                .ten(request.ten())
                .email(request.email())
                .soDienThoai(request.soDienThoai())
                .build();
        return nguoiDungRepository.save(nguoiDung);
    }

    @Transactional
    public DangNhapResponse dangNhap(@Valid DangNhapRequest dto) {
        NguoiDung nguoiDung = layNguoiDungTheoTaiKhoan(dto.taiKhoan());
        if (!passwordEncoder.matches(dto.matKhau(), nguoiDung.getMatKhau())) {
            throw new AppException(ErrorCode.INVALID_CREDENTIALS);
        }
        if (!Boolean.TRUE.equals(nguoiDung.getTrangThai())) {
            throw new AppException(ErrorCode.ACCOUNT_LOCKED);
        }
        return taoVaLuuPhienDangNhap(nguoiDung);
    }

    @Transactional
    public DangNhapResponse lamMoiToken(String refreshTokenStr) {
        if (refreshTokenStr == null || !jwtUtil.refreshTokenHopLe(refreshTokenStr)) {
            throw new AppException(ErrorCode.REFRESH_TOKEN_INVALID);
        }

        RefreshToken stored = refreshTokenRepository.findByToken(refreshTokenStr)
                .orElseThrow(() -> new AppException(ErrorCode.REFRESH_TOKEN_INVALID));

        if (stored.isRevoked() || stored.getExpiresAt().isBefore(Instant.now())) {
            throw new AppException(ErrorCode.REFRESH_TOKEN_INVALID);
        }

        NguoiDung nguoiDung = stored.getNguoiDung();
        if (!Boolean.TRUE.equals(nguoiDung.getTrangThai())) {
            throw new AppException(ErrorCode.ACCOUNT_LOCKED);
        }

        stored.setRevoked(true);
        refreshTokenRepository.save(stored);

        return taoVaLuuPhienDangNhap(nguoiDung);
    }

    @Transactional
    public void dangXuat(String refreshTokenStr, Integer currentUserId) {
        if (refreshTokenStr != null && !refreshTokenStr.isBlank()) {
            refreshTokenRepository.findByToken(refreshTokenStr).ifPresent(rt -> {
                rt.setRevoked(true);
                refreshTokenRepository.save(rt);
            });
            return;
        }
        if (currentUserId != null) {
            refreshTokenRepository.revokeAllByNguoiDung(currentUserId);
        }
    }

    @Transactional
    public void dangXuatTatCa(Integer currentUserId) {
        if (currentUserId != null) {
            refreshTokenRepository.revokeAllByNguoiDung(currentUserId);
        }
    }

    private DangNhapResponse taoVaLuuPhienDangNhap(NguoiDung nguoiDung) {
        String accessToken = jwtUtil.taoAccessToken(
                nguoiDung.getMaNguoiDung(),
                nguoiDung.getTaiKhoan(),
                nguoiDung.getVaiTro()
        );
        String refreshToken = jwtUtil.taoRefreshToken(
                nguoiDung.getMaNguoiDung(),
                nguoiDung.getTaiKhoan(),
                nguoiDung.getVaiTro()
        );

        RefreshToken refreshEntity = RefreshToken.builder()
                .token(refreshToken)
                .nguoiDung(nguoiDung)
                .expiresAt(Instant.now().plusMillis(jwtUtil.getJwtRefreshExpiration()))
                .revoked(false)
                .build();
        refreshTokenRepository.save(refreshEntity);

        NguoiDungResponse userDto = chuyenSangDto(nguoiDung);
        return DangNhapResponse.builder()
                .token(accessToken)
                .accessToken(accessToken)
                .refreshToken(refreshToken)
                .tokenType("Bearer")
                .expiresIn(jwtUtil.getJwtExpiration())
                .nguoiDung(userDto)
                .permissions(userDto.permissions())
                .build();
    }

    private NguoiDungResponse chuyenSangDto(NguoiDung nguoiDung) {
        return NguoiDungResponse.builder()
                .maNguoiDung(nguoiDung.getMaNguoiDung())
                .taiKhoan(nguoiDung.getTaiKhoan())
                .ho(nguoiDung.getHo())
                .ten(nguoiDung.getTen())
                .email(nguoiDung.getEmail())
                .soDienThoai(nguoiDung.getSoDienThoai())
                .vaiTro(nguoiDung.getVaiTro())
                .ngayTao(nguoiDung.getNgayTao())
                .ngayCapNhat(nguoiDung.getNgayCapNhat())
                .trangThai(Boolean.TRUE.equals(nguoiDung.getTrangThai()))
                .permissions(rbacService.layDanhSachQuyen(nguoiDung.getVaiTro()))
                .build();
    }

    @Transactional
    public NguoiDungResponse doiTrangThaiNguoiDung(Integer maNguoiDung, Integer currentAdminId) {
        if (Objects.equals(maNguoiDung, currentAdminId)) {
            throw new AppException(ErrorCode.CANNOT_MODIFY_SELF);
        }
        NguoiDung nguoiDung = layNguoiDungTheoId(maNguoiDung);
        boolean nextStatus = !Boolean.TRUE.equals(nguoiDung.getTrangThai());
        if (!nextStatus) {
            kiemTraAdminCuoiCung(nguoiDung);
        }
        nguoiDung.setTrangThai(nextStatus);
        NguoiDung saved = nguoiDungRepository.save(nguoiDung);
        if (!nextStatus) {
            refreshTokenRepository.revokeAllByNguoiDung(maNguoiDung);
        }
        return chuyenSangDto(saved);
    }

    @Transactional
    public NguoiDungResponse doiVaiTroNguoiDung(Integer maNguoiDung, VaiTro vaiTroMoi, Integer currentAdminId) {
        if (Objects.equals(maNguoiDung, currentAdminId)) {
            throw new AppException(ErrorCode.CANNOT_MODIFY_SELF);
        }
        NguoiDung nguoiDung = layNguoiDungTheoId(maNguoiDung);
        if (nguoiDung.getVaiTro() == VaiTro.ADMIN && vaiTroMoi != VaiTro.ADMIN) {
            kiemTraAdminCuoiCung(nguoiDung);
        }
        nguoiDung.setVaiTro(vaiTroMoi);
        NguoiDung saved = nguoiDungRepository.save(nguoiDung);
        refreshTokenRepository.revokeAllByNguoiDung(maNguoiDung);
        return chuyenSangDto(saved);
    }

    private void kiemTraAdminCuoiCung(NguoiDung target) {
        if (target.getVaiTro() == VaiTro.ADMIN && Boolean.TRUE.equals(target.getTrangThai())) {
            long activeAdmins = nguoiDungRepository.findAll().stream()
                    .filter(u -> u.getVaiTro() == VaiTro.ADMIN && Boolean.TRUE.equals(u.getTrangThai()))
                    .count();
            if (activeAdmins <= 1) {
                throw new AppException(ErrorCode.LAST_ADMIN_REQUIRED);
            }
        }
    }

    public NguoiDung layNguoiDungTheoSDT(String soDienThoai) {
        return nguoiDungRepository.findBySoDienThoai(soDienThoai)
                .orElse(null);
    }
}
