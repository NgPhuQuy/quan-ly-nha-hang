package com.npq.quanlynhahangapis.entity;

import com.npq.quanlynhahangapis.entity.enums.TrangThaiDatLich;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "dat_lich", indexes = {
        @Index(name = "idx_dat_lich_trang_thai_ngay_gio", columnList = "trang_thai, ngay, gio"),
        @Index(name = "idx_dat_lich_ngay_trang_thai", columnList = "ngay, trang_thai")
})
@Builder
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class DatLich {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer maDatLich;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ma_khach_hang", nullable = false)
    private NguoiDung nguoiDung;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ma_chi_nhanh", nullable = false)
    private ChiNhanh chiNhanh;
    private Integer soKhach;

    private LocalDate ngay;
    private LocalTime gio;
    private String ghiChu;

    @Enumerated(EnumType.STRING)
    @Builder.Default
    private TrangThaiDatLich trangThai = TrangThaiDatLich.CHO_XAC_NHAN;

    @OneToMany(mappedBy = "datLich", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    @Builder.Default
    private List<DatMon> listDatMon = new ArrayList<>();

}
