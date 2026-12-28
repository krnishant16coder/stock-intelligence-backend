CREATE TABLE IF NOT EXISTS alert_rules (
    id BIGINT NOT NULL AUTO_INCREMENT,
    stock_id BIGINT NOT NULL,
    threshold_pct DOUBLE NOT NULL,
    direction VARCHAR(8) NOT NULL DEFAULT 'BOTH',
    severity VARCHAR(16) NOT NULL DEFAULT 'HIGH',
    cooldown_hours INTEGER NOT NULL DEFAULT 24,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    last_triggered_at DATETIME(6),
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    CONSTRAINT fk_alert_rules_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_alert_rules_stock ON alert_rules (stock_id);
CREATE INDEX ix_alert_rules_active ON alert_rules (active);
