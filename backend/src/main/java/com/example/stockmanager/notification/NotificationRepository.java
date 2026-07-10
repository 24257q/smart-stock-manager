package com.example.stockmanager.notification;



import org.springframework.data.jpa.repository.JpaRepository;

import org.springframework.stereotype.Repository;



import java.time.LocalDateTime;

import java.util.List;

import java.util.Optional;



@Repository

public interface NotificationRepository extends JpaRepository<Notification, Long> {



    List<Notification> findByDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);



    List<Notification> findByReadFalseAndDismissedFalseAndCompanyIdOrderByCreatedAtDesc(Long companyId);



    Optional<Notification> findByIdAndCompanyId(Long id, Long companyId);



    Optional<Notification> findTopByCompanyIdAndEntityTypeAndEntityIdAndDismissedFalseAndCreatedAtAfterOrderByCreatedAtDesc(

            Long companyId, String entityType, Long entityId, LocalDateTime since);



    boolean existsByCompanyIdAndTypeAndEntityTypeAndEntityIdAndDismissedFalseAndCreatedAtAfter(

            Long companyId,

            NotificationType type,

            String entityType,

            Long entityId,

            LocalDateTime since);

    Optional<Notification> findTopByCompanyIdAndTypeAndEntityTypeAndEntityIdAndDismissedFalseOrderByCreatedAtDesc(
            Long companyId, NotificationType type, String entityType, Long entityId);

    List<Notification> findByCompanyIdAndEntityTypeAndEntityIdAndDismissedFalse(

            Long companyId, String entityType, Long entityId);

}


