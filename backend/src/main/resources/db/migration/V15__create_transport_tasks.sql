CREATE TYPE transport_status AS ENUM ('AVAILABLE', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED');

CREATE TABLE transport_tasks (
    id                      BIGSERIAL PRIMARY KEY,
    company_id              BIGINT NOT NULL REFERENCES companies (id),
    product_id              BIGINT NOT NULL REFERENCES products (id),
    source_warehouse_id     BIGINT NOT NULL REFERENCES warehouses (id),
    destination_warehouse_id BIGINT NOT NULL REFERENCES warehouses (id),
    quantity                INTEGER NOT NULL CHECK (quantity > 0),
    reason                  TEXT,
    status                  transport_status NOT NULL DEFAULT 'AVAILABLE',
    created_by_user_id      BIGINT NOT NULL REFERENCES users (id),
    assigned_user_id        BIGINT REFERENCES users (id),
    stock_movement_id       BIGINT REFERENCES stock_movements (id),
    assigned_at             TIMESTAMP,
    completed_at            TIMESTAMP,
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_transport_different_warehouses CHECK (source_warehouse_id <> destination_warehouse_id)
);

CREATE INDEX idx_transport_tasks_company_id ON transport_tasks (company_id);
CREATE INDEX idx_transport_tasks_status ON transport_tasks (status);
CREATE INDEX idx_transport_tasks_assigned_user ON transport_tasks (assigned_user_id);
