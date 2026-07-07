package com.example.stockmanager.audit;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.user.User;
import com.example.stockmanager.user.UserRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
public class AuditLogService {

    private final AuditLogRepository auditLogRepository;
    private final CurrentUserService currentUserService;
    private final CompanyService companyService;
    private final UserRepository userRepository;

    public AuditLogService(
            AuditLogRepository auditLogRepository,
            CurrentUserService currentUserService,
            CompanyService companyService,
            UserRepository userRepository) {
        this.auditLogRepository = auditLogRepository;
        this.currentUserService = currentUserService;
        this.companyService = companyService;
        this.userRepository = userRepository;
    }

    @Transactional
    public void record(
            AuditAction action,
            String entityType,
            Long entityId,
            String description,
            String metadataJson,
            Long companyId) {
        User user = currentUserService.getCurrentUser();
        persistLog(action, entityType, entityId, description, metadataJson, companyId, user.getId(), user.getEmail());
    }

    @Transactional
    public void recordForEvent(
            AuditAction action,
            String entityType,
            Long entityId,
            String description,
            Long companyId,
            Long userId,
            String userEmail) {
        persistLog(action, entityType, entityId, description, null, companyId, userId, userEmail);
    }

    private void persistLog(
            AuditAction action,
            String entityType,
            Long entityId,
            String description,
            String metadataJson,
            Long companyId,
            Long userId,
            String userEmail) {
        AuditLog log = new AuditLog();
        log.setAction(action);
        log.setEntityType(entityType);
        log.setEntityId(entityId);
        log.setDescription(description);
        log.setMetadataJson(metadataJson);
        log.setUserEmail(userEmail != null ? userEmail : "system");

        if (userId != null) {
            userRepository.findById(userId).ifPresent(log::setUser);
        }

        if (companyId != null) {
            log.setCompany(companyService.getCompanyOrThrow(companyId));
        }

        auditLogRepository.save(log);
    }

    @Transactional(readOnly = true)
    public List<AuditLogResponse> findAll(
            Long requestedCompanyId,
            AuditAction action,
            String entityType,
            Long userId,
            LocalDateTime startDate,
            LocalDateTime endDate) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);

        Specification<AuditLog> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            predicates.add(cb.equal(root.get("company").get("id"), companyId));

            if (action != null) {
                predicates.add(cb.equal(root.get("action"), action));
            }
            if (entityType != null && !entityType.isBlank()) {
                predicates.add(cb.equal(root.get("entityType"), entityType.trim()));
            }
            if (userId != null) {
                predicates.add(cb.equal(root.get("user").get("id"), userId));
            }
            if (startDate != null) {
                predicates.add(cb.greaterThanOrEqualTo(root.get("createdAt"), startDate));
            }
            if (endDate != null) {
                predicates.add(cb.lessThanOrEqualTo(root.get("createdAt"), endDate));
            }

            query.orderBy(cb.desc(root.get("createdAt")));
            return cb.and(predicates.toArray(new Predicate[0]));
        };

        return auditLogRepository.findAll(spec).stream()
                .map(AuditLogMapper::toResponse)
                .toList();
    }

    private Long resolveReadCompanyId(Long requestedCompanyId) {
        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId query parameter is required for super admin");
            }
            return requestedCompanyId;
        }
        return currentUserService.requireCompanyId();
    }
}
