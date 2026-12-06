package com.npq.quanlynhahangapis.controller;

import com.npq.quanlynhahangapis.service.RbacService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/rbac")
@RequiredArgsConstructor
public class RbacController {

    private final RbacService rbacService;

    @GetMapping("/matrix")
    @PreAuthorize("hasRole('ADMIN') or hasRole('QUAN_LY')")
    public ResponseEntity<?> layMaTranPhanQuyen() {
        return ResponseEntity.ok(rbacService.layMaTranPhanQuyen());
    }
}
