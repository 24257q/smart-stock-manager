CREATE TABLE stocks (
    id              BIGSERIAL PRIMARY KEY,
    company_id      BIGINT NOT NULL REFERENCES companies (id),
    product_id      BIGINT NOT NULL REFERENCES products (id),
    warehouse_id    BIGINT NOT NULL REFERENCES warehouses (id),
    quantity        INTEGER NOT NULL DEFAULT 0,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_stocks_product_warehouse UNIQUE (product_id, warehouse_id),
    CONSTRAINT chk_stocks_quantity_non_negative CHECK (quantity >= 0)
);

CREATE INDEX idx_stocks_company_id ON stocks (company_id);
CREATE INDEX idx_stocks_product_id ON stocks (product_id);
CREATE INDEX idx_stocks_warehouse_id ON stocks (warehouse_id);
