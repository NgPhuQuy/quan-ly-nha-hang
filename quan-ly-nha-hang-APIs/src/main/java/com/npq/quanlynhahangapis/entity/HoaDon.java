package com.npq.quanlynhahangapis.entity;

import com.npq.quanlynhahangapis.entity.enums.Nguon;
import com.npq.quanlynhahangapis.entity.enums.TrangThaiHoaDon;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.springframework.context.annotation.EnableMBeanExport;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "hoa_don", indexes = {
        @Index(name = "idx_hoa_don_ngay_lap_trang_thai", columnList = "ngay_lap_hoa_don, trang_thai")
})
@Builder
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class HoaDon {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer maHoaDon;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ma_nhan_vien")
    private NguoiDung nguoiLapHoaDon;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ma_khach_hang")
    private NguoiDung khachHang;

    @Builder.Default
    @Enumerated(EnumType.STRING)
    private Nguon nguon = Nguon.VANG_LAI;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ma_ban")
    private Ban ban;

    @Builder.Default
    @Enumerated(EnumType.STRING)
    private TrangThaiHoaDon trangThai = TrangThaiHoaDon.DANG_PHUC_VU;

    @Column(precision = 14, scale = 2)
    @Builder.Default
    private BigDecimal tongTien = BigDecimal.ZERO;

    @CreationTimestamp
    private LocalDateTime ngayLapHoaDon;

    @OneToMany(mappedBy = "hoaDon", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    @Builder.Default
    private List<ChiTietHoaDon> listChiTietHoaDon = new ArrayList<>();
}
