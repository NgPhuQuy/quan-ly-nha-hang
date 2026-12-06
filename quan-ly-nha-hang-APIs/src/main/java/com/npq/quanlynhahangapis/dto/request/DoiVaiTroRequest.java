package com.npq.quanlynhahangapis.dto.request;

import com.npq.quanlynhahangapis.entity.enums.VaiTro;
import jakarta.validation.constraints.NotNull;

public record DoiVaiTroRequest(
        @NotNull(message = "Vai trò không được để trống!")
        VaiTro vaiTro
) {
}
