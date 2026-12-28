-- V1 schema for Stock Intelligence backend (MySQL 8+).
-- JSON-ish payloads use TEXT for portability (JSON can be adopted later).

CREATE TABLE IF NOT EXISTS stocks (
    id BIGINT NOT NULL AUTO_INCREMENT,
    symbol VARCHAR(32) NOT NULL,
    company_name VARCHAR(255) NOT NULL,
    exchange VARCHAR(16) NOT NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    CONSTRAINT uq_stocks_symbol_exchange UNIQUE (symbol, exchange)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS watchlists (
    id BIGINT NOT NULL AUTO_INCREMENT,
    name VARCHAR(128) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS watchlist_stocks (
    id BIGINT NOT NULL AUTO_INCREMENT,
    watchlist_id BIGINT NOT NULL,
    stock_id BIGINT NOT NULL,
    added_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    CONSTRAINT uq_watchlist_stock UNIQUE (watchlist_id, stock_id),
    CONSTRAINT fk_watchlist_stocks_watchlist FOREIGN KEY (watchlist_id) REFERENCES watchlists (id) ON DELETE CASCADE,
    CONSTRAINT fk_watchlist_stocks_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_watchlist_stocks_watchlist ON watchlist_stocks (watchlist_id);

CREATE TABLE IF NOT EXISTS analysis_schedules (
    id BIGINT NOT NULL AUTO_INCREMENT,
    watchlist_id BIGINT NOT NULL,
    frequency VARCHAR(16) NOT NULL DEFAULT 'DAILY',
    timezone VARCHAR(64) NOT NULL DEFAULT 'Asia/Kolkata',
    next_run_at DATETIME(6),
    last_run_at DATETIME(6),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (id),
    CONSTRAINT uq_analysis_schedules_watchlist UNIQUE (watchlist_id),
    CONSTRAINT fk_analysis_schedules_watchlist FOREIGN KEY (watchlist_id) REFERENCES watchlists (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS market_data (
    id BIGINT NOT NULL AUTO_INCREMENT,
    stock_id BIGINT NOT NULL,
    price DECIMAL(19, 4),
    open_price DECIMAL(19, 4),
    high_price DECIMAL(19, 4),
    low_price DECIMAL(19, 4),
    close_price DECIMAL(19, 4),
    volume BIGINT,
    trading_date DATE NOT NULL,
    data_source VARCHAR(32) NOT NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    CONSTRAINT uq_market_data_bar UNIQUE (stock_id, trading_date, data_source),
    CONSTRAINT fk_market_data_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_market_data_stock_date ON market_data (stock_id, trading_date);

CREATE TABLE IF NOT EXISTS news_articles (
    id BIGINT NOT NULL AUTO_INCREMENT,
    stock_id BIGINT,
    title TEXT NOT NULL,
    summary TEXT,
    source VARCHAR(128),
    url TEXT,
    published_at DATETIME(6),
    data_source VARCHAR(32),
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (id),
    CONSTRAINT fk_news_articles_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_news_stock_published ON news_articles (stock_id, published_at DESC);

CREATE TABLE IF NOT EXISTS analysis_reports (
    id BIGINT NOT NULL AUTO_INCREMENT,
    watchlist_id BIGINT NOT NULL,
    period_start DATETIME(6),
    period_end DATETIME(6),
    generated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    summary TEXT,
    stocks_analyzed INTEGER NOT NULL DEFAULT 0,
    trigger_type VARCHAR(16) NOT NULL DEFAULT 'MANUAL',
    PRIMARY KEY (id),
    CONSTRAINT fk_analysis_reports_watchlist FOREIGN KEY (watchlist_id) REFERENCES watchlists (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_reports_watchlist ON analysis_reports (watchlist_id, generated_at DESC);

CREATE TABLE IF NOT EXISTS stock_analysis (
    id BIGINT NOT NULL AUTO_INCREMENT,
    report_id BIGINT NOT NULL,
    stock_id BIGINT NOT NULL,
    `signal` VARCHAR(32),
    risk_level VARCHAR(16),
    price_trend VARCHAR(64),
    fundamental_trend VARCHAR(64),
    news_impact VARCHAR(64),
    summary TEXT,
    key_reasons TEXT,
    confidence DOUBLE,
    critical_alert BOOLEAN NOT NULL DEFAULT FALSE,
    rule_metrics TEXT,
    PRIMARY KEY (id),
    CONSTRAINT fk_stock_analysis_report FOREIGN KEY (report_id) REFERENCES analysis_reports (id) ON DELETE CASCADE,
    CONSTRAINT fk_stock_analysis_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_stock_analysis_report ON stock_analysis (report_id);
CREATE INDEX ix_stock_analysis_stock ON stock_analysis (stock_id);

CREATE TABLE IF NOT EXISTS alerts (
    id BIGINT NOT NULL AUTO_INCREMENT,
    stock_id BIGINT NOT NULL,
    alert_type VARCHAR(32) NOT NULL,
    severity VARCHAR(16) NOT NULL,
    message TEXT NOT NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    status VARCHAR(16) NOT NULL DEFAULT 'NEW',
    dedup_key VARCHAR(255),
    PRIMARY KEY (id),
    CONSTRAINT fk_alerts_stock FOREIGN KEY (stock_id) REFERENCES stocks (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_alerts_status_created ON alerts (status, created_at DESC);
CREATE INDEX ix_alerts_stock ON alerts (stock_id, created_at DESC);
CREATE INDEX ix_alerts_dedup ON alerts (dedup_key);

CREATE TABLE IF NOT EXISTS notification_logs (
    id BIGINT NOT NULL AUTO_INCREMENT,
    alert_id BIGINT,
    channel VARCHAR(16) NOT NULL DEFAULT 'EMAIL',
    recipient VARCHAR(255),
    subject TEXT,
    sent_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    status VARCHAR(16) NOT NULL,
    error_message TEXT,
    PRIMARY KEY (id),
    CONSTRAINT fk_notification_logs_alert FOREIGN KEY (alert_id) REFERENCES alerts (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
