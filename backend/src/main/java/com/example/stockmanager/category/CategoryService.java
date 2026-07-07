package com.example.stockmanager.category;

import com.example.stockmanager.event.AfterCommitEventPublisher;
import com.example.stockmanager.event.CategoryChangedEvent;
import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.user.Role;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class CategoryService {

    private final CategoryRepository categoryRepository;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final AfterCommitEventPublisher eventPublisher;

    public CategoryService(
            CategoryRepository categoryRepository,
            CompanyService companyService,
            CurrentUserService currentUserService,
            AfterCommitEventPublisher eventPublisher) {
        this.categoryRepository = categoryRepository;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public List<CategoryResponse> findAll(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return categoryRepository.findAllByCompanyId(companyId).stream()
                .map(CategoryMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public CategoryResponse findById(Long id) {
        return CategoryMapper.toResponse(getAccessibleCategory(id));
    }

    @Transactional
    public CategoryResponse create(CategoryRequest request, Long requestedCompanyId) {
        currentUserService.assertCanModify();
        assertCanManageCategories();

        Long companyId = currentUserService.isSuperAdmin()
                ? currentUserService.resolveCompanyScope(requestedCompanyId)
                : currentUserService.requireCompanyId();

        validateUniqueName(request.name(), companyId, null);

        Category category = new Category();
        category.setCompany(companyService.getCompanyOrThrow(companyId));
        applyRequest(category, request);

        Category saved = categoryRepository.save(category);
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new CategoryChangedEvent(
                AuditAction.CATEGORY_CREATE,
                saved.getId(),
                saved.getName(),
                "Category created: " + saved.getName(),
                companyId,
                user.getId(),
                user.getEmail()));
        return CategoryMapper.toResponse(saved);
    }

    @Transactional
    public CategoryResponse update(Long id, CategoryRequest request) {
        currentUserService.assertCanModify();
        assertCanManageCategories();

        Category category = getAccessibleCategory(id);
        validateUniqueName(request.name(), category.getCompany().getId(), category.getId());
        applyRequest(category, request);

        Category saved = categoryRepository.save(category);
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new CategoryChangedEvent(
                AuditAction.CATEGORY_UPDATE,
                saved.getId(),
                saved.getName(),
                "Category updated: " + saved.getName(),
                category.getCompany().getId(),
                user.getId(),
                user.getEmail()));
        return CategoryMapper.toResponse(saved);
    }

    @Transactional
    public void delete(Long id) {
        currentUserService.assertCanDelete();
        assertCanManageCategories();

        Category category = getAccessibleCategory(id);
        Long companyId = category.getCompany().getId();
        String name = category.getName();
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new CategoryChangedEvent(
                AuditAction.CATEGORY_DELETE,
                id,
                name,
                "Category deleted: " + name,
                companyId,
                user.getId(),
                user.getEmail()));
        categoryRepository.delete(category);
    }

    public Category getAccessibleCategory(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return categoryRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Category not found"));
        }

        Long companyId = currentUserService.requireCompanyId();
        return categoryRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Category not found"));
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

    private void assertCanManageCategories() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(Role.COMPANY_ADMIN)) {
            throw new ForbiddenException("Only company admin can manage categories");
        }
    }

    private void validateUniqueName(String name, Long companyId, Long excludeId) {
        boolean exists = excludeId == null
                ? categoryRepository.existsByNameAndCompanyId(name.trim(), companyId)
                : categoryRepository.existsByNameAndCompanyIdAndIdNot(name.trim(), companyId, excludeId);
        if (exists) {
            throw new BadRequestException("Category name already exists for this company");
        }
    }

    private void applyRequest(Category category, CategoryRequest request) {
        category.setName(request.name().trim());
        category.setDescription(request.description());
        if (request.active() != null) {
            category.setActive(request.active());
        }
    }
}
