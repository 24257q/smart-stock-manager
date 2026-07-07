ALTER TABLE notifications ADD COLUMN IF NOT EXISTS dismissed BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE alerts ADD COLUMN IF NOT EXISTS dismissed BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS idx_notifications_company_dismissed ON notifications (company_id, dismissed);
CREATE INDEX IF NOT EXISTS idx_alerts_company_dismissed ON alerts (company_id, dismissed);
