package com.example.stockmanager.product;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface ProductRepository extends JpaRepository<Product, Long> {

    Optional<Product> findByIdAndCompanyId(Long id, Long companyId);

    List<Product> findAllByCompanyId(Long companyId);

    boolean existsByReferenceAndCompanyId(String reference, Long companyId);

    boolean existsByReferenceAndCompanyIdAndIdNot(String reference, Long companyId, Long id);

    boolean existsByBarcodeAndCompanyId(String barcode, Long companyId);

    boolean existsByBarcodeAndCompanyIdAndIdNot(String barcode, Long companyId, Long id);

    Optional<Product> findByBarcodeAndCompanyId(String barcode, Long companyId);

    @Query("""
            SELECT p FROM Product p
            WHERE p.company.id = :companyId
            AND (
                LOWER(p.name) LIKE LOWER(CONCAT('%', :search, '%'))
                OR LOWER(p.reference) LIKE LOWER(CONCAT('%', :search, '%'))
                OR LOWER(p.barcode) LIKE LOWER(CONCAT('%', :search, '%'))
            )
            """)
    List<Product> searchByCompanyId(@Param("companyId") Long companyId, @Param("search") String search);
}
