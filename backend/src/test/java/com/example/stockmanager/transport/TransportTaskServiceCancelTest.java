package com.example.stockmanager.transport;

import com.example.stockmanager.audit.AuditLogService;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.email.TransportEmailService;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.warehouse.Warehouse;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.stock.StockService;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.warehouse.WarehouseService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TransportTaskServiceCancelTest {

    @Mock private TransportTaskRepository transportTaskRepository;
    @Mock private TransportTaskItemRepository transportTaskItemRepository;
    @Mock private StockService stockService;
    @Mock private StockRepository stockRepository;
    @Mock private ProductService productService;
    @Mock private WarehouseService warehouseService;
    @Mock private CompanyService companyService;
    @Mock private CurrentUserService currentUserService;
    @Mock private AuditLogService auditLogService;
    @Mock private TransportEmailService transportEmailService;
    @Mock private TransportNotificationService transportNotificationService;

    @InjectMocks
    private TransportTaskService transportTaskService;

    @Test
    void cancel_resetsTaskToAvailable() {
        User transporter = user(5L, Role.STOCK_TRANSPORTER);
        TransportTask task = buildTask(TransportStatus.IN_PROGRESS, transporter);

        when(currentUserService.getCurrentUser()).thenReturn(transporter);
        when(currentUserService.requireCompanyId()).thenReturn(10L);
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.hasRole(Role.STOCK_TRANSPORTER)).thenReturn(true);
        when(transportTaskRepository.findByIdAndCompanyId(1L, 10L)).thenReturn(Optional.of(task));
        when(transportTaskRepository.save(any(TransportTask.class))).thenAnswer(inv -> inv.getArgument(0));
        when(transportTaskItemRepository.findByTransportTaskIdWithProduct(1L)).thenReturn(java.util.List.of());

        var response = transportTaskService.cancel(1L, new TransportCancelRequest("Vehicle breakdown"));

        assertEquals(TransportStatus.AVAILABLE, task.getStatus());
        assertEquals(null, task.getAssignedUser());
        assertEquals(null, task.getAssignedAt());
        assertEquals("Vehicle breakdown", task.getCancellationReason());
        verify(transportEmailService).notifyCreatorTaskCancelled(eq(task), eq(transporter), eq("Vehicle breakdown"));
        verify(transportNotificationService).notifyTransportersReavailable(task, "Vehicle breakdown");
        assertEquals(TransportStatus.AVAILABLE, response.status());
    }

    @Test
    void cancel_rejectsOtherTransporter() {
        User assigned = user(5L, Role.STOCK_TRANSPORTER);
        User other = user(6L, Role.STOCK_TRANSPORTER);
        TransportTask task = buildTask(TransportStatus.IN_PROGRESS, assigned);

        when(currentUserService.getCurrentUser()).thenReturn(other);
        when(currentUserService.requireCompanyId()).thenReturn(10L);
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.hasRole(Role.STOCK_TRANSPORTER)).thenReturn(true);
        when(transportTaskRepository.findByIdAndCompanyId(1L, 10L)).thenReturn(Optional.of(task));

        assertThrows(ForbiddenException.class,
                () -> transportTaskService.cancel(1L, new TransportCancelRequest("Too far")));
    }

    @Test
    void cancel_rejectsCompletedTask() {
        User transporter = user(5L, Role.STOCK_TRANSPORTER);
        TransportTask task = buildTask(TransportStatus.COMPLETED, transporter);

        when(currentUserService.getCurrentUser()).thenReturn(transporter);
        when(currentUserService.requireCompanyId()).thenReturn(10L);
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.hasRole(Role.STOCK_TRANSPORTER)).thenReturn(true);
        when(transportTaskRepository.findByIdAndCompanyId(1L, 10L)).thenReturn(Optional.of(task));

        assertThrows(com.example.stockmanager.common.BadRequestException.class,
                () -> transportTaskService.cancel(1L, new TransportCancelRequest("Late")));
    }

    private User user(Long id, Role role) {
        User user = new User();
        user.setId(id);
        user.setRole(role);
        user.setEmail("user" + id + "@test.com");
        user.setFirstName("Test");
        user.setLastName("User");
        Company company = new Company();
        company.setId(10L);
        user.setCompany(company);
        return user;
    }

    private TransportTask buildTask(TransportStatus status, User assigned) {
        Company company = new Company();
        company.setId(10L);
        company.setName("Acme");

        User creator = user(1L, Role.STOCK_MANAGER);

        Product product = new Product();
        product.setId(100L);
        product.setName("Widget");
        product.setReference("W-1");
        product.setCompany(company);

        Warehouse source = new Warehouse();
        source.setId(200L);
        source.setName("Source WH");
        source.setCompany(company);

        Warehouse destination = new Warehouse();
        destination.setId(201L);
        destination.setName("Dest WH");
        destination.setCompany(company);

        TransportTask task = new TransportTask();
        task.setId(1L);
        task.setCompany(company);
        task.setProduct(product);
        task.setSourceWarehouse(source);
        task.setDestinationWarehouse(destination);
        task.setStatus(status);
        task.setTaskType(TransportTaskType.WAREHOUSE_TRANSFER);
        task.setCreatedBy(creator);
        task.setAssignedUser(assigned);
        task.setAssignedAt(java.time.LocalDateTime.now());
        task.setQuantity(2);
        return task;
    }
}
