CREATE TYPE alert_type AS ENUM ('LOW_STOCK', 'OUT_OF_STOCK', 'SYSTEM');

CREATE TABLE alerts (
    id              BIGSERIAL PRIMARY KEY,
    company_id      BIGINT NOT NULL REFERENCES companies (id),
    product_id      BIGINT NOT NULL REFERENCES products (id),
    warehouse_id    BIGINT NOT NULL REFERENCES warehouses (id),
    type            alert_type NOT NULL,
    message         TEXT NOT NULL,
    read            BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_alerts_company_id ON alerts (company_id);
CREATE INDEX idx_alerts_product_id ON alerts (product_id);
CREATE INDEX idx_alerts_warehouse_id ON alerts (warehouse_id);
CREATE INDEX idx_alerts_read ON alerts (read);
CREATE INDEX idx_alerts_created_at ON alerts (created_at);
