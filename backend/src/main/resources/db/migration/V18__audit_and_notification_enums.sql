-- Align PostgreSQL enums with Java AuditAction and NotificationType values
-- used by transport/delivery workflows (take, cancel, complete, notifications).

ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'DELIVERY_ACCEPTED';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'DELIVERY_COMPLETED';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'DELIVERY_CANCELLED';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'TRANSPORT_CANCELLED';

ALTER TYPE notification_type ADD VALUE IF NOT EXISTS 'TRANSPORT';
