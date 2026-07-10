-- Batch stock operations grouping multiple movements
CREATE TABLE stock_operations (
    id                   BIGSERIAL PRIMARY KEY,
    company_id           BIGINT NOT NULL REFERENCES companies (id),
    user_id              BIGINT NOT NULL REFERENCES users (id),
    type                 movement_type NOT NULL,
    reason               TEXT,
    delivery_required    BOOLEAN NOT NULL DEFAULT FALSE,
    client_name          VARCHAR(255),
    delivery_maps_url    TEXT,
    delivery_latitude    DOUBLE PRECISION,
    delivery_longitude   DOUBLE PRECISION,
    created_at           TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_stock_operations_company_id ON stock_operations (company_id);
CREATE INDEX idx_stock_operations_created_at ON stock_operations (created_at);

ALTER TABLE stock_movements
    ADD COLUMN operation_id BIGINT REFERENCES stock_operations (id);

CREATE INDEX idx_stock_movements_operation_id ON stock_movements (operation_id);

-- Transport task types and client delivery support
CREATE TYPE transport_task_type AS ENUM ('WAREHOUSE_TRANSFER', 'CLIENT_DELIVERY');

ALTER TABLE transport_tasks
    ADD COLUMN task_type transport_task_type NOT NULL DEFAULT 'WAREHOUSE_TRANSFER',
    ADD COLUMN operation_id BIGINT REFERENCES stock_operations (id),
    ADD COLUMN client_name VARCHAR(255),
    ADD COLUMN delivery_maps_url TEXT,
    ADD COLUMN delivery_latitude DOUBLE PRECISION,
    ADD COLUMN delivery_longitude DOUBLE PRECISION;

ALTER TABLE transport_tasks
    ALTER COLUMN destination_warehouse_id DROP NOT NULL;

ALTER TABLE transport_tasks
    DROP CONSTRAINT IF EXISTS chk_transport_different_warehouses;

ALTER TABLE transport_tasks
    ADD CONSTRAINT chk_transport_different_warehouses
        CHECK (
            destination_warehouse_id IS NULL
            OR source_warehouse_id <> destination_warehouse_id
        );

-- Multi-product transport/delivery lines
CREATE TABLE transport_task_items (
    id                  BIGSERIAL PRIMARY KEY,
    transport_task_id   BIGINT NOT NULL REFERENCES transport_tasks (id) ON DELETE CASCADE,
    product_id          BIGINT NOT NULL REFERENCES products (id),
    quantity            INTEGER NOT NULL CHECK (quantity > 0),
    stock_movement_id   BIGINT REFERENCES stock_movements (id)
);

CREATE INDEX idx_transport_task_items_task_id ON transport_task_items (transport_task_id);

-- Backfill items for existing single-product transport tasks
INSERT INTO transport_task_items (transport_task_id, product_id, quantity, stock_movement_id)
SELECT id, product_id, quantity, stock_movement_id
FROM transport_tasks;

-- Extended audit actions for journal
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'STOCK_OPERATION_BATCH';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'TRANSPORT_TAKEN';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'TRANSPORT_COMPLETED';
ALTER TYPE audit_action ADD VALUE IF NOT EXISTS 'DELIVERY_CREATED';
