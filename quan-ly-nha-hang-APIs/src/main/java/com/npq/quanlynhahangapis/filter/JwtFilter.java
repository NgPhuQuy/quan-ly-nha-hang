package com.npq.quanlynhahangapis.filter;

import com.npq.quanlynhahangapis.entity.NguoiDung;
import com.npq.quanlynhahangapis.repository.NguoiDungRepository;
import com.npq.quanlynhahangapis.service.RbacService;
import com.npq.quanlynhahangapis.utils.JwtUtil;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.jspecify.annotations.NonNull;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

@Component
@RequiredArgsConstructor
public class JwtFilter extends OncePerRequestFilter {

    private final JwtUtil jwtUtil;
    private final NguoiDungRepository nguoiDungRepository;
    private final RbacService rbacService;

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            @NonNull HttpServletResponse response,
            @NonNull FilterChain filterChain
    ) throws ServletException, IOException {
        String authHeader = request.getHeader("Authorization");
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = authHeader.substring(7);

        if (jwtUtil.accessTokenHopLe(token)) {
            Integer maNguoiDung = jwtUtil.layMaNDTuToken(token);
            if (maNguoiDung != null) {
                NguoiDung user = nguoiDungRepository.findById(maNguoiDung).orElse(null);
                if (user != null && Boolean.TRUE.equals(user.getTrangThai())) {
                    List<SimpleGrantedAuthority> authorities = new ArrayList<>();
                    authorities.add(new SimpleGrantedAuthority("ROLE_" + user.getVaiTro().name()));
                    rbacService.layDanhSachQuyen(user.getVaiTro())
                            .forEach(perm -> authorities.add(new SimpleGrantedAuthority(perm)));

                    UsernamePasswordAuthenticationToken authToken =
                            new UsernamePasswordAuthenticationToken(user.getMaNguoiDung(), null, authorities);
                    SecurityContextHolder.getContext().setAuthentication(authToken);
                }
            }
        }

        filterChain.doFilter(request, response);
    }
}
