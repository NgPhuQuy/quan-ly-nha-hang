package com.npq.quanlynhahangapis.repository;

import com.npq.quanlynhahangapis.entity.RefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, Long> {
    Optional<RefreshToken> findByToken(String token);

    @Modifying
    @Query("UPDATE RefreshToken rt SET rt.revoked = true WHERE rt.nguoiDung.maNguoiDung = :maNguoiDung AND rt.revoked = false")
    void revokeAllByNguoiDung(@Param("maNguoiDung") Integer maNguoiDung);
}
