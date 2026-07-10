package com.example.stockmanager.stock;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface StockRepository extends JpaRepository<Stock, Long> {

    Optional<Stock> findByIdAndCompanyId(Long id, Long companyId);

    List<Stock> findAllByCompanyId(Long companyId);

    List<Stock> findAllByProductIdAndCompanyId(Long productId, Long companyId);

    List<Stock> findAllByWarehouseIdAndCompanyId(Long warehouseId, Long companyId);

    Optional<Stock> findByProductIdAndWarehouseIdAndCompanyId(Long productId, Long warehouseId, Long companyId);

    Optional<Stock> findByProductIdAndWarehouseId(Long productId, Long warehouseId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT s FROM Stock s WHERE s.product.id = :productId AND s.warehouse.id = :warehouseId AND s.company.id = :companyId")
    Optional<Stock> findByProductIdAndWarehouseIdAndCompanyIdForUpdate(
            @Param("productId") Long productId,
            @Param("warehouseId") Long warehouseId,
            @Param("companyId") Long companyId);

    @Query("""
            SELECT s FROM Stock s
            JOIN s.product p
            WHERE s.company.id = :companyId
            AND s.quantity <= p.minThreshold
            """)
    List<Stock> findLowStockByCompanyId(@Param("companyId") Long companyId);

    @Query("""
            SELECT COUNT(s) FROM Stock s
            WHERE s.company.id = :companyId
            AND s.quantity = 0
            """)
    long countOutOfStockByCompanyId(@Param("companyId") Long companyId);

    @Query("""
            SELECT COALESCE(SUM(s.quantity), 0)
            FROM Stock s
            WHERE s.product.id = :productId
            AND s.company.id = :companyId
            """)
    int sumQuantityByProductIdAndCompanyId(
            @Param("productId") Long productId,
            @Param("companyId") Long companyId);
}
