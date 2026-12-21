package com.npq.quanlynhahangapis.service;

import com.npq.quanlynhahangapis.repository.DatLichRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalTime;

@Service
@RequiredArgsConstructor
public class DatLichScheduledJob {
    private final DatLichRepository datLichRepository;

    @Scheduled(fixedRate = 10 * 60 * 1000)
    public void tuDongDanhDauVangMat() {
        datLichRepository.danhDauLichQuaHan(LocalDate.now(), LocalTime.now());
    }
}
