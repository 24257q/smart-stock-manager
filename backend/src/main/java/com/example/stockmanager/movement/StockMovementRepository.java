package com.example.stockmanager.movement;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface StockMovementRepository extends JpaRepository<StockMovement, Long>, JpaSpecificationExecutor<StockMovement> {

    List<StockMovement> findAllByCompanyIdOrderByCreatedAtDesc(Long companyId);

    @Query("""
            SELECT COALESCE(SUM(m.quantity), 0)
            FROM StockMovement m
            WHERE m.company.id = :companyId
            AND m.product.id = :productId
            AND m.type = :type
            AND m.createdAt >= :since
            """)
    int sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
            @Param("companyId") Long companyId,
            @Param("productId") Long productId,
            @Param("type") MovementType type,
            @Param("since") LocalDateTime since);

    @Query("""
            SELECT COALESCE(SUM(m.quantity), 0)
            FROM StockMovement m
            WHERE m.company.id = :companyId
            AND m.product.id = :productId
            AND m.type = :type
            AND m.createdAt >= :from
            AND m.createdAt < :to
            """)
    int sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtBetween(
            @Param("companyId") Long companyId,
            @Param("productId") Long productId,
            @Param("type") MovementType type,
            @Param("from") LocalDateTime from,
            @Param("to") LocalDateTime to);

    @Query("""
            SELECT COALESCE(SUM(m.quantity), 0)
            FROM StockMovement m
            WHERE m.company.id = :companyId
            AND m.sourceWarehouse.id = :warehouseId
            AND m.type = :type
            AND m.createdAt >= :since
            """)
    int sumQuantityByCompanyIdAndSourceWarehouseIdAndTypeAndCreatedAtAfter(
            @Param("companyId") Long companyId,
            @Param("warehouseId") Long warehouseId,
            @Param("type") MovementType type,
            @Param("since") LocalDateTime since);

    List<StockMovement> findByCompanyIdAndProductIdAndTypeAndCreatedAtAfterOrderByCreatedAtAsc(
            Long companyId,
            Long productId,
            MovementType type,
            LocalDateTime since);

    long countByCompanyIdAndProductId(Long companyId, Long productId);
}
