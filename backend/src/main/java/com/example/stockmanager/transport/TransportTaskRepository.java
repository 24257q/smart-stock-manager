package com.example.stockmanager.transport;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface TransportTaskRepository extends JpaRepository<TransportTask, Long> {

    Optional<TransportTask> findByIdAndCompanyId(Long id, Long companyId);

    List<TransportTask> findByCompanyIdAndStatusOrderByCreatedAtDesc(Long companyId, TransportStatus status);

    List<TransportTask> findByCompanyIdAndStatusInOrderByCreatedAtDesc(
            Long companyId, List<TransportStatus> statuses);

    List<TransportTask> findByCompanyIdAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
            Long companyId, Long assignedUserId, TransportStatus status);

    List<TransportTask> findByCompanyIdAndTaskTypeAndStatusOrderByCreatedAtDesc(
            Long companyId, TransportTaskType taskType, TransportStatus status);

    List<TransportTask> findByCompanyIdAndTaskTypeAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
            Long companyId, TransportTaskType taskType, Long assignedUserId, TransportStatus status);
}
