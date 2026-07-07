package com.example.stockmanager.alert;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface AlertRepository extends JpaRepository<Alert, Long> {

    Optional<Alert> findByIdAndCompanyId(Long id, Long companyId);

    List<Alert> findByDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);

    List<Alert> findByReadFalseAndDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);

    boolean existsByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(
            Long productId, Long warehouseId, Long companyId);

    List<Alert> findByDismissedFalseAndCompanyId(Long companyId);
}
