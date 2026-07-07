package com.example.stockmanager.auth;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyRepository;
import com.example.stockmanager.config.JwtService;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.user.UserMapper;
import com.example.stockmanager.user.UserRepository;
import com.example.stockmanager.user.UserResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final CompanyRepository companyRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final AuthenticationManager authenticationManager;
    private final CurrentUserService currentUserService;
    private final long jwtExpirationMs;

    public AuthService(
            UserRepository userRepository,
            CompanyRepository companyRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            AuthenticationManager authenticationManager,
            CurrentUserService currentUserService,
            @Value("${app.jwt.expiration-ms}") long jwtExpirationMs) {
        this.userRepository = userRepository;
        this.companyRepository = companyRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.authenticationManager = authenticationManager;
        this.currentUserService = currentUserService;
        this.jwtExpirationMs = jwtExpirationMs;
    }

    @Transactional
    public AuthResponse register(RegisterRequest request) {
        if (userRepository.existsByEmail(request.email())) {
            throw new BadRequestException("Email already in use");
        }

        boolean isBootstrap = userRepository.count() == 0;
        User user = isBootstrap ? createBootstrapUser(request) : createCompanyUser(request);

        return buildAuthResponse(user);
    }

    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest request) {
        authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(request.email(), request.password())
        );

        User user = userRepository.findByEmail(request.email())
                .orElseThrow(() -> new BadRequestException("Invalid email or password"));

        if (!Boolean.TRUE.equals(user.getActive())) {
            throw new BadRequestException("User account is disabled");
        }

        return buildAuthResponse(user);
    }

    @Transactional(readOnly = true)
    public UserResponse getCurrentUser() {
        return UserMapper.toResponse(currentUserService.getCurrentUser());
    }

    @Transactional
    public void changePassword(ChangePasswordRequest request) {
        User user = currentUserService.getCurrentUser();
        if (!passwordEncoder.matches(request.currentPassword(), user.getPassword())) {
            throw new BadRequestException("Current password is incorrect");
        }
        if (request.currentPassword().equals(request.newPassword())) {
            throw new BadRequestException("New password must be different from current password");
        }
        user.setPassword(passwordEncoder.encode(request.newPassword()));
        userRepository.save(user);
    }

    private User createBootstrapUser(RegisterRequest request) {
        Role role = request.role() != null ? request.role() : Role.SUPER_ADMIN;
        if (role != Role.SUPER_ADMIN) {
            throw new BadRequestException("First user must be SUPER_ADMIN");
        }

        User user = new User();
        user.setEmail(request.email());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setFirstName(request.firstName());
        user.setLastName(request.lastName());
        user.setRole(Role.SUPER_ADMIN);
        user.setActive(true);
        return userRepository.save(user);
    }

    private User createCompanyUser(RegisterRequest request) {
        if (request.companyName() == null || request.companyName().isBlank()) {
            throw new BadRequestException("Company name is required for registration");
        }

        Company company = new Company();
        company.setName(request.companyName().trim());
        company.setEmail(request.companyEmail());
        company.setPhone(request.companyPhone());
        company.setAddress(request.companyAddress());
        company.setActive(true);
        company = companyRepository.save(company);

        Role role = request.role() != null ? request.role() : Role.COMPANY_ADMIN;
        if (role == Role.SUPER_ADMIN) {
            throw new BadRequestException("Cannot self-register as SUPER_ADMIN");
        }

        User user = new User();
        user.setCompany(company);
        user.setEmail(request.email());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setFirstName(request.firstName());
        user.setLastName(request.lastName());
        user.setRole(role);
        user.setActive(true);
        return userRepository.save(user);
    }

    private AuthResponse buildAuthResponse(User user) {
        String token = jwtService.generateToken(
                user,
                user.getId(),
                user.getCompanyId(),
                user.getRole().name()
        );

        return new AuthResponse(token, "Bearer", jwtExpirationMs, UserMapper.toResponse(user));
    }
}
