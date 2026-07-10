package com.example.stockmanager.transport;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface TransportTaskItemRepository extends JpaRepository<TransportTaskItem, Long> {

    @Query("""
            SELECT i FROM TransportTaskItem i
            JOIN FETCH i.product
            WHERE i.transportTask.id = :taskId
            ORDER BY i.id ASC
            """)
    List<TransportTaskItem> findByTransportTaskIdWithProduct(@Param("taskId") Long taskId);

    List<TransportTaskItem> findByTransportTaskIdOrderByIdAsc(Long transportTaskId);
}
