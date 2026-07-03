package com.example.stockmanager.alert;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface AlertRepository extends JpaRepository<Alert, Long> {

    Optional<Alert> findByIdAndCompanyId(Long id, Long companyId);

    List<Alert> findAllByCompanyIdOrderByCreatedAtDesc(Long companyId);

    List<Alert> findByReadFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);

    boolean existsByProductIdAndWarehouseIdAndReadFalseAndCompanyId(
            Long productId, Long warehouseId, Long companyId);
}
