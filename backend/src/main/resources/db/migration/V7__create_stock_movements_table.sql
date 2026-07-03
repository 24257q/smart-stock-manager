CREATE TYPE movement_type AS ENUM ('IN', 'OUT', 'TRANSFER', 'ADJUSTMENT');

CREATE TABLE stock_movements (
    id                      BIGSERIAL PRIMARY KEY,
    company_id              BIGINT NOT NULL REFERENCES companies (id),
    product_id              BIGINT NOT NULL REFERENCES products (id),
    source_warehouse_id     BIGINT REFERENCES warehouses (id),
    destination_warehouse_id BIGINT REFERENCES warehouses (id),
    user_id                 BIGINT NOT NULL REFERENCES users (id),
    type                    movement_type NOT NULL,
    quantity                INTEGER NOT NULL,
    previous_quantity       INTEGER,
    new_quantity            INTEGER,
    reason                  TEXT,
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_stock_movements_company_id ON stock_movements (company_id);
CREATE INDEX idx_stock_movements_product_id ON stock_movements (product_id);
CREATE INDEX idx_stock_movements_source_warehouse_id ON stock_movements (source_warehouse_id);
CREATE INDEX idx_stock_movements_destination_warehouse_id ON stock_movements (destination_warehouse_id);
CREATE INDEX idx_stock_movements_user_id ON stock_movements (user_id);
CREATE INDEX idx_stock_movements_type ON stock_movements (type);
CREATE INDEX idx_stock_movements_created_at ON stock_movements (created_at);
