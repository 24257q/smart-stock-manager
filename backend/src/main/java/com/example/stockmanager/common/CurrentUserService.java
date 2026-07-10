package com.example.stockmanager.common;

import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.user.UserRepository;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;

@Service
public class CurrentUserService {

    private final UserRepository userRepository;

    public CurrentUserService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    public User getCurrentUser() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()
                || "anonymousUser".equals(authentication.getPrincipal())) {
            throw new ForbiddenException("User not authenticated");
        }

        String email = authentication.getName();
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new NotFoundException("Authenticated user not found"));
    }

    public Long getCurrentCompanyId() {
        User user = getCurrentUser();
        if (user.getRole() == Role.SUPER_ADMIN) {
            return null;
        }
        Long companyId = user.getCompanyId();
        if (companyId == null) {
            throw new BadRequestException("User is not associated with a company");
        }
        return companyId;
    }

    public Long requireCompanyId() {
        Long companyId = getCurrentCompanyId();
        if (companyId == null) {
            throw new BadRequestException("Company context is required for this operation");
        }
        return companyId;
    }

    public void assertCanModify() {
        if (hasRole(Role.AUDITOR)) {
            throw new ForbiddenException("Auditors have read-only access");
        }
    }

    public void assertNotStockTransporter() {
        if (!isSuperAdmin() && hasRole(Role.STOCK_TRANSPORTER)) {
            throw new ForbiddenException("Stock transporters cannot access this resource");
        }
    }

    public void assertCanDelete() {
        assertCanModify();
        if (hasRole(Role.INVENTORY_EMPLOYEE)) {
            throw new ForbiddenException("Inventory employees cannot delete resources");
        }
    }

    public void assertCompanyAccess(Long companyId) {
        if (companyId == null) {
            return;
        }
        if (isSuperAdmin()) {
            return;
        }
        if (!companyId.equals(requireCompanyId())) {
            throw new ForbiddenException("Cannot access another company's data");
        }
    }

    public Long resolveCompanyScope(Long requestedCompanyId) {
        if (isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId is required for super admin on this operation");
            }
            return requestedCompanyId;
        }
        Long companyId = requireCompanyId();
        if (requestedCompanyId != null && !requestedCompanyId.equals(companyId)) {
            throw new ForbiddenException("Cannot access another company's data");
        }
        return companyId;
    }

    public boolean isSuperAdmin() {
        return getCurrentUser().getRole() == Role.SUPER_ADMIN;
    }

    public boolean hasRole(Role role) {
        return getCurrentUser().getRole() == role;
    }

    public boolean hasAnyRole(Role... roles) {
        Role currentRole = getCurrentUser().getRole();
        for (Role role : roles) {
            if (currentRole == role) {
                return true;
            }
        }
        return false;
    }
}
