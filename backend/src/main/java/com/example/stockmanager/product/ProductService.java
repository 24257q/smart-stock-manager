package com.example.stockmanager.product;

import com.example.stockmanager.event.AfterCommitEventPublisher;
import com.example.stockmanager.event.ProductAuditEvent;
import com.example.stockmanager.category.Category;
import com.example.stockmanager.category.CategoryService;
import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.user.Role;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

@Service
public class ProductService {

    private final ProductRepository productRepository;
    private final StockRepository stockRepository;
    private final CategoryService categoryService;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final AfterCommitEventPublisher eventPublisher;

    public ProductService(
            ProductRepository productRepository,
            StockRepository stockRepository,
            CategoryService categoryService,
            CompanyService companyService,
            CurrentUserService currentUserService,
            AfterCommitEventPublisher eventPublisher) {
        this.productRepository = productRepository;
        this.stockRepository = stockRepository;
        this.categoryService = categoryService;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public List<ProductResponse> findAll(Long requestedCompanyId, String search) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        List<Product> products = (search == null || search.isBlank())
                ? productRepository.findAllByCompanyId(companyId)
                : productRepository.searchByCompanyId(companyId, search.trim());
        return products.stream().map(ProductMapper::toResponse).toList();
    }

    @Transactional(readOnly = true)
    public ProductResponse findById(Long id) {
        return ProductMapper.toResponse(getAccessibleProduct(id));
    }

    @Transactional(readOnly = true)
    public ProductBarcodeResponse findByBarcode(String code, Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        Product product = productRepository.findByBarcodeAndCompanyId(code, companyId)
                .orElseThrow(() -> new NotFoundException("Product not found for barcode: " + code));

        List<ProductStockResponse> stocks = stockRepository
                .findAllByProductIdAndCompanyId(product.getId(), companyId)
                .stream()
                .map(this::toStockResponse)
                .toList();

        return new ProductBarcodeResponse(ProductMapper.toResponse(product), stocks);
    }

    @Transactional
    public ProductResponse create(ProductRequest request, Long requestedCompanyId) {
        currentUserService.assertCanModify();
        assertCanManageProducts();

        Long companyId = currentUserService.isSuperAdmin()
                ? currentUserService.resolveCompanyScope(requestedCompanyId)
                : currentUserService.requireCompanyId();

        Category category = categoryService.getAccessibleCategory(request.categoryId());
        if (!category.getCompany().getId().equals(companyId)) {
            throw new BadRequestException("Category does not belong to your company");
        }

        validateUniqueFields(request, companyId, null);

        Product product = new Product();
        product.setCompany(companyService.getCompanyOrThrow(companyId));
        product.setCategory(category);
        applyRequest(product, request);

        Product saved = productRepository.save(product);
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new ProductAuditEvent(
                AuditAction.PRODUCT_CREATE,
                saved.getId(),
                "Product created: " + saved.getName(),
                companyId,
                user.getId(),
                user.getEmail()));
        return ProductMapper.toResponse(saved);
    }

    @Transactional
    public ProductResponse update(Long id, ProductRequest request) {
        currentUserService.assertCanModify();
        assertCanManageProducts();

        Product product = getAccessibleProduct(id);
        Category category = categoryService.getAccessibleCategory(request.categoryId());
        if (!category.getCompany().getId().equals(product.getCompany().getId())) {
            throw new BadRequestException("Category does not belong to your company");
        }

        validateUniqueFields(request, product.getCompany().getId(), product.getId());

        product.setCategory(category);
        applyRequest(product, request);

        Product saved = productRepository.save(product);
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new ProductAuditEvent(
                AuditAction.PRODUCT_UPDATE,
                saved.getId(),
                "Product updated: " + saved.getName(),
                product.getCompany().getId(),
                user.getId(),
                user.getEmail()));
        return ProductMapper.toResponse(saved);
    }

    @Transactional
    public void delete(Long id) {
        currentUserService.assertCanDelete();
        assertCanManageProducts();

        Product product = getAccessibleProduct(id);
        Long companyId = product.getCompany().getId();
        var user = currentUserService.getCurrentUser();
        eventPublisher.publish(new ProductAuditEvent(
                AuditAction.PRODUCT_DELETE,
                id,
                "Product deleted: " + product.getName(),
                companyId,
                user.getId(),
                user.getEmail()));
        productRepository.delete(product);
    }

    public Product getAccessibleProduct(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return productRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Product not found"));
        }

        Long companyId = currentUserService.requireCompanyId();
        return productRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Product not found"));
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

    private void assertCanManageProducts() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(Role.COMPANY_ADMIN, Role.STOCK_MANAGER)) {
            throw new ForbiddenException("You do not have permission to manage products");
        }
    }

    private void validateUniqueFields(ProductRequest request, Long companyId, Long excludeId) {
        String reference = request.reference().trim();
        boolean referenceExists = excludeId == null
                ? productRepository.existsByReferenceAndCompanyId(reference, companyId)
                : productRepository.existsByReferenceAndCompanyIdAndIdNot(reference, companyId, excludeId);
        if (referenceExists) {
            throw new BadRequestException("Product reference already exists for this company");
        }

        if (request.barcode() != null && !request.barcode().isBlank()) {
            String barcode = request.barcode().trim();
            boolean barcodeExists = excludeId == null
                    ? productRepository.existsByBarcodeAndCompanyId(barcode, companyId)
                    : productRepository.existsByBarcodeAndCompanyIdAndIdNot(barcode, companyId, excludeId);
            if (barcodeExists) {
                throw new BadRequestException("Product barcode already exists for this company");
            }
        }
    }

    private void applyRequest(Product product, ProductRequest request) {
        product.setName(request.name().trim());
        product.setReference(request.reference().trim());
        product.setBarcode(blankToNull(request.barcode()));
        product.setQrCode(blankToNull(request.qrCode()));
        product.setPrice(request.price() != null ? request.price() : BigDecimal.ZERO);
        product.setMinThreshold(request.minThreshold() != null ? request.minThreshold() : 0);
        product.setUnit(request.unit() != null && !request.unit().isBlank() ? request.unit().trim() : "UNIT");
        product.setDescription(request.description());
        if (request.active() != null) {
            product.setActive(request.active());
        }
    }

    private ProductStockResponse toStockResponse(Stock stock) {
        return new ProductStockResponse(
                stock.getWarehouse().getId(),
                stock.getWarehouse().getName(),
                stock.getQuantity()
        );
    }

    private String blankToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
