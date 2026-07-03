package com.example.stockmanager.user;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyService;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class UserService {

    private final UserRepository userRepository;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final PasswordEncoder passwordEncoder;

    public UserService(
            UserRepository userRepository,
            CompanyService companyService,
            CurrentUserService currentUserService,
            PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional(readOnly = true)
    public List<UserResponse> findAll(Long requestedCompanyId) {
        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId != null) {
                return userRepository.findAllByCompanyId(requestedCompanyId).stream()
                        .map(UserMapper::toResponse)
                        .toList();
            }
            return userRepository.findAll().stream()
                    .map(UserMapper::toResponse)
                    .toList();
        }

        Long companyId = currentUserService.requireCompanyId();
        return userRepository.findAllByCompanyId(companyId).stream()
                .map(UserMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public UserResponse findById(Long id) {
        User user = getAccessibleUser(id);
        return UserMapper.toResponse(user);
    }

    @Transactional
    public UserResponse create(UserRequest request) {
        currentUserService.assertCanModify();

        if (userRepository.existsByEmail(request.email())) {
            throw new BadRequestException("Email already in use");
        }

        if (request.password() == null || request.password().isBlank()) {
            throw new BadRequestException("Password is required");
        }

        User user = new User();
        user.setEmail(request.email().trim().toLowerCase());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setFirstName(request.firstName().trim());
        user.setLastName(request.lastName().trim());
        user.setRole(request.role());
        user.setActive(request.active() != null ? request.active() : true);
        user.setCompany(resolveCompanyForWrite(request.companyId(), request.role()));

        validateRoleAssignment(user.getRole());

        return UserMapper.toResponse(userRepository.save(user));
    }

    @Transactional
    public UserResponse update(Long id, UserRequest request) {
        currentUserService.assertCanModify();

        User user = getAccessibleUser(id);

        if (!user.getEmail().equalsIgnoreCase(request.email())
                && userRepository.existsByEmail(request.email())) {
            throw new BadRequestException("Email already in use");
        }

        user.setEmail(request.email().trim().toLowerCase());
        user.setFirstName(request.firstName().trim());
        user.setLastName(request.lastName().trim());
        user.setRole(request.role());
        if (request.active() != null) {
            user.setActive(request.active());
        }
        if (request.password() != null && !request.password().isBlank()) {
            user.setPassword(passwordEncoder.encode(request.password()));
        }

        Company company = resolveCompanyForWrite(request.companyId(), request.role());
        if (user.getRole() != Role.SUPER_ADMIN) {
            user.setCompany(company);
        } else {
            user.setCompany(null);
        }

        validateRoleAssignment(user.getRole());

        return UserMapper.toResponse(userRepository.save(user));
    }

    @Transactional
    public void delete(Long id) {
        currentUserService.assertCanDelete();

        User user = getAccessibleUser(id);
        User current = currentUserService.getCurrentUser();

        if (user.getId().equals(current.getId())) {
            throw new BadRequestException("You cannot delete your own account");
        }

        userRepository.delete(user);
    }

    private User getAccessibleUser(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return userRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("User not found"));
        }

        Long companyId = currentUserService.requireCompanyId();
        return userRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("User not found"));
    }

    private Company resolveCompanyForWrite(Long requestedCompanyId, Role role) {
        if (role == Role.SUPER_ADMIN) {
            if (!currentUserService.isSuperAdmin()) {
                throw new ForbiddenException("Only super admin can assign SUPER_ADMIN role");
            }
            return null;
        }

        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId is required when creating a company user");
            }
            return companyService.getCompanyOrThrow(requestedCompanyId);
        }

        if (requestedCompanyId != null
                && !requestedCompanyId.equals(currentUserService.requireCompanyId())) {
            throw new ForbiddenException("Cannot assign user to another company");
        }

        return companyService.getCompanyOrThrow(currentUserService.requireCompanyId());
    }

    private void validateRoleAssignment(Role role) {
        if (role == Role.SUPER_ADMIN && !currentUserService.isSuperAdmin()) {
            throw new ForbiddenException("Only super admin can assign SUPER_ADMIN role");
        }
    }
}
