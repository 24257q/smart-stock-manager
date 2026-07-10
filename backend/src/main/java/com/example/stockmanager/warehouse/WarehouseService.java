package com.example.stockmanager.warehouse;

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
public class WarehouseService {

    private final WarehouseRepository warehouseRepository;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;

    public WarehouseService(
            WarehouseRepository warehouseRepository,
            CompanyService companyService,
            CurrentUserService currentUserService) {
        this.warehouseRepository = warehouseRepository;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<WarehouseResponse> findAll(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return warehouseRepository.findAllByCompanyId(companyId).stream()
                .map(WarehouseMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public WarehouseResponse findById(Long id) {
        return WarehouseMapper.toResponse(getAccessibleWarehouse(id));
    }

    @Transactional
    public WarehouseResponse create(WarehouseRequest request, Long requestedCompanyId) {
        currentUserService.assertCanModify();
        assertCanManageWarehouses();

        Long companyId = currentUserService.isSuperAdmin()
                ? currentUserService.resolveCompanyScope(requestedCompanyId)
                : currentUserService.requireCompanyId();

        validateUniqueName(request.name(), companyId, null);

        Warehouse warehouse = new Warehouse();
        warehouse.setCompany(companyService.getCompanyOrThrow(companyId));
        applyRequest(warehouse, request);

        return WarehouseMapper.toResponse(warehouseRepository.save(warehouse));
    }

    @Transactional
    public WarehouseResponse update(Long id, WarehouseRequest request) {
        currentUserService.assertCanModify();
        assertCanManageWarehouses();

        Warehouse warehouse = getAccessibleWarehouse(id);
        validateUniqueName(request.name(), warehouse.getCompany().getId(), warehouse.getId());
        applyRequest(warehouse, request);

        return WarehouseMapper.toResponse(warehouseRepository.save(warehouse));
    }

    @Transactional
    public void delete(Long id) {
        currentUserService.assertCanDelete();
        assertCanManageWarehouses();

        Warehouse warehouse = getAccessibleWarehouse(id);
        warehouseRepository.delete(warehouse);
    }

    public Warehouse getAccessibleWarehouse(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return warehouseRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Warehouse not found"));
        }

        Long companyId = currentUserService.requireCompanyId();
        return warehouseRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Warehouse not found"));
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

    private void assertCanManageWarehouses() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(Role.COMPANY_ADMIN)) {
            throw new ForbiddenException("Only company admin can manage warehouses");
        }
    }

    private void validateUniqueName(String name, Long companyId, Long excludeId) {
        boolean exists = excludeId == null
                ? warehouseRepository.existsByNameAndCompanyId(name.trim(), companyId)
                : warehouseRepository.existsByNameAndCompanyIdAndIdNot(name.trim(), companyId, excludeId);
        if (exists) {
            throw new BadRequestException("Warehouse name already exists for this company");
        }
    }

    private void applyRequest(Warehouse warehouse, WarehouseRequest request) {
        warehouse.setName(request.name().trim());
        warehouse.setLocation(request.location());
        warehouse.setLatitude(request.latitude());
        warehouse.setLongitude(request.longitude());
        if (request.active() != null) {
            warehouse.setActive(request.active());
        }
    }
}
