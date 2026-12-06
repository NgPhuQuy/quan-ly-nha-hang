package com.npq.quanlynhahangapis.dto.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.Builder;

import java.util.List;

@Builder
@JsonInclude(JsonInclude.Include.NON_NULL)
public record DangNhapResponse(
        String token,
        String accessToken,
        String refreshToken,
        String tokenType,
        long expiresIn,
        NguoiDungResponse nguoiDung,
        List<String> permissions
) {
}
