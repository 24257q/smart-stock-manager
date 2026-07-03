CREATE TABLE products (
    id              BIGSERIAL PRIMARY KEY,
    company_id      BIGINT NOT NULL REFERENCES companies (id),
    category_id     BIGINT NOT NULL REFERENCES categories (id),
    name            VARCHAR(255) NOT NULL,
    reference       VARCHAR(100) NOT NULL,
    barcode         VARCHAR(100),
    qr_code         VARCHAR(255),
    price           NUMERIC(12, 2) NOT NULL DEFAULT 0,
    min_threshold   INTEGER NOT NULL DEFAULT 0,
    unit            VARCHAR(50) NOT NULL DEFAULT 'UNIT',
    description     TEXT,
    active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_products_reference_company UNIQUE (company_id, reference)
);

CREATE UNIQUE INDEX idx_products_barcode_company
    ON products (company_id, barcode)
    WHERE barcode IS NOT NULL;

CREATE INDEX idx_products_company_id ON products (company_id);
CREATE INDEX idx_products_category_id ON products (category_id);
CREATE INDEX idx_products_reference ON products (reference);
CREATE INDEX idx_products_barcode ON products (barcode);
CREATE INDEX idx_products_name ON products (name);
