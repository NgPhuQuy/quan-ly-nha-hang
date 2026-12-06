package com.npq.quanlynhahangapis.utils;

import com.npq.quanlynhahangapis.entity.enums.VaiTro;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import lombok.Getter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.UUID;
import java.util.function.Function;

@Component
@Slf4j
public class JwtUtil {
    public static final String TOKEN_TYPE_ACCESS = "ACCESS";
    public static final String TOKEN_TYPE_REFRESH = "REFRESH";

    @Value("${jwt.secret}")
    private String jwtSecret;

    @Getter
    @Value("${jwt.expiration}")
    private long jwtExpiration;

    @Getter
    @Value("${jwt.refresh-expiration:604800000}")
    private long jwtRefreshExpiration;

    private SecretKey getSigningKey() {
        return Keys.hmacShaKeyFor(jwtSecret.getBytes(StandardCharsets.UTF_8));
    }

    public String taoToken(Integer maNguoiDung, String taiKhoan, VaiTro vaiTro) {
        return taoAccessToken(maNguoiDung, taiKhoan, vaiTro);
    }

    public String taoAccessToken(Integer maNguoiDung, String taiKhoan, VaiTro vaiTro) {
        return buildToken(maNguoiDung, taiKhoan, vaiTro, TOKEN_TYPE_ACCESS, jwtExpiration);
    }

    public String taoRefreshToken(Integer maNguoiDung, String taiKhoan, VaiTro vaiTro) {
        return buildToken(maNguoiDung, taiKhoan, vaiTro, TOKEN_TYPE_REFRESH, jwtRefreshExpiration);
    }

    private String buildToken(Integer maNguoiDung, String taiKhoan, VaiTro vaiTro, String tokenType, long ttlMs) {
        Date now = new Date();
        return Jwts.builder()
                .id(UUID.randomUUID().toString())
                .issuer("quan-ly-nha-hang-api")
                .subject(taiKhoan)
                .claim("maNguoiDung", maNguoiDung)
                .claim("vaiTro", vaiTro.name())
                .claim("type", tokenType)
                .issuedAt(now)
                .expiration(new Date(now.getTime() + ttlMs))
                .signWith(getSigningKey())
                .compact();
    }

    public String layTKTuToken(String token) {
        return layClaim(token, Claims::getSubject);
    }

    public Integer layMaNDTuToken(String token) {
        Claims claims = layTatCaClaim(token);
        return claims.get("maNguoiDung", Integer.class);
    }

    public String layVaiTroTuToken(String token) {
        Claims claims = layTatCaClaim(token);
        return claims.get("vaiTro", String.class);
    }

    public String layLoaiToken(String token) {
        Claims claims = layTatCaClaim(token);
        return claims.get("type", String.class);
    }

    private <T> T layClaim(String token, Function<Claims, T> claimsResolver) {
        Claims claims = layTatCaClaim(token);
        return claimsResolver.apply(claims);
    }

    private Claims layTatCaClaim(String token) {
        return Jwts.parser()
                .verifyWith(getSigningKey())
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    public boolean tokenHopLe(String token) {
        try {
            Claims claims = layTatCaClaim(token);
            return claims.getExpiration().after(new Date());
        } catch (JwtException | IllegalArgumentException e) {
            return false;
        }
    }

    public boolean accessTokenHopLe(String token) {
        try {
            Claims claims = layTatCaClaim(token);
            String type = claims.get("type", String.class);
            return claims.getExpiration().after(new Date())
                    && (type == null || TOKEN_TYPE_ACCESS.equals(type));
        } catch (JwtException | IllegalArgumentException e) {
            return false;
        }
    }

    public boolean refreshTokenHopLe(String token) {
        try {
            Claims claims = layTatCaClaim(token);
            String type = claims.get("type", String.class);
            return claims.getExpiration().after(new Date())
                    && TOKEN_TYPE_REFRESH.equals(type);
        } catch (JwtException | IllegalArgumentException e) {
            return false;
        }
    }
}
