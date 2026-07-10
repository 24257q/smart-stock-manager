ALTER TABLE transport_tasks
    ADD COLUMN cancellation_reason TEXT,
    ADD COLUMN cancelled_at TIMESTAMP,
    ADD COLUMN cancelled_by_user_id BIGINT REFERENCES users (id);

CREATE TYPE email_notification_kind AS ENUM (
    'STOCK_LOW',
    'STOCK_OUT',
    'TRANSPORT_NEW',
    'TRANSPORT_ACCEPTED',
    'TRANSPORT_COMPLETED',
    'TRANSPORT_CANCELLED_CREATOR',
    'TRANSPORT_REAVAILABLE'
);

CREATE TABLE email_notification_logs (
    id              BIGSERIAL PRIMARY KEY,
    company_id      BIGINT NOT NULL REFERENCES companies (id),
    recipient_email VARCHAR(255) NOT NULL,
    kind            email_notification_kind NOT NULL,
    entity_type     VARCHAR(64) NOT NULL,
    entity_id       BIGINT NOT NULL,
    sent_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_email_notification UNIQUE (kind, entity_type, entity_id, recipient_email)
);

CREATE INDEX idx_email_notification_logs_company ON email_notification_logs (company_id);
