CREATE TYPE audit_action AS ENUM (
    'STOCK_IN',
    'STOCK_OUT',
    'STOCK_TRANSFER',
    'STOCK_ADJUSTMENT',
    'PRODUCT_CREATE',
    'PRODUCT_UPDATE',
    'PRODUCT_DELETE',
    'CATEGORY_CREATE',
    'CATEGORY_UPDATE',
    'CATEGORY_DELETE',
    'WAREHOUSE_CREATE',
    'WAREHOUSE_UPDATE',
    'WAREHOUSE_DELETE',
    'USER_CREATE',
    'USER_UPDATE',
    'USER_DELETE',
    'ALERT_CREATED',
    'ALERT_READ',
    'LOGIN',
    'REGISTER'
);

CREATE TABLE audit_logs (
    id              BIGSERIAL PRIMARY KEY,
    company_id      BIGINT REFERENCES companies(id) ON DELETE SET NULL,
    user_id         BIGINT REFERENCES users(id) ON DELETE SET NULL,
    user_email      VARCHAR(255) NOT NULL,
    action          audit_action NOT NULL,
    entity_type     VARCHAR(64) NOT NULL,
    entity_id       BIGINT,
    description     TEXT NOT NULL,
    metadata_json   TEXT,
    ip_address      VARCHAR(45),
    created_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_audit_logs_company_id ON audit_logs(company_id);
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at DESC);

COMMENT ON TABLE audit_logs IS 'Immutable audit trail - append only, no updates or deletes';
