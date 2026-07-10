package com.example.stockmanager.alert;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface AlertRepository extends JpaRepository<Alert, Long> {

    Optional<Alert> findByIdAndCompanyId(Long id, Long companyId);

    @org.springframework.data.jpa.repository.Query("""
            SELECT a FROM Alert a
            JOIN FETCH a.product
            JOIN FETCH a.warehouse
            JOIN FETCH a.company
            WHERE a.id = :id
            """)
    Optional<Alert> findByIdWithDetails(@org.springframework.data.repository.query.Param("id") Long id);

    List<Alert> findByDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);

    List<Alert> findByReadFalseAndDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);

    boolean existsByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(
            Long productId, Long warehouseId, Long companyId);

    Optional<Alert> findByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(
            Long productId, Long warehouseId, Long companyId);

    List<Alert> findByProductIdAndWarehouseIdAndDismissedFalseAndCompanyId(
            Long productId, Long warehouseId, Long companyId);

    List<Alert> findByDismissedFalseAndCompanyId(Long companyId);
}
