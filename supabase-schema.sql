-- ============================================
-- MINHKHOA AI AGENT - SUPABASE SCHEMA
-- Multi-Agent Architecture
-- ============================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- 1. MESSAGE BUFFER TABLE
-- Lưu trữ tin nhắn từ Zalo để gộp và xử lý
-- ============================================
CREATE TABLE IF NOT EXISTS message_buffer (
    id SERIAL PRIMARY KEY,
    chat_id VARCHAR(100) NOT NULL,
    user_name VARCHAR(200),
    type VARCHAR(50) NOT NULL,  -- text, voice, image, document
    content TEXT,
    attachments JSONB,
    status VARCHAR(50) DEFAULT 'pending',  -- pending, processing, completed, failed
    created_at TIMESTAMP DEFAULT NOW(),
    processed_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_message_buffer_status ON message_buffer(status);
CREATE INDEX IF NOT EXISTS idx_message_buffer_chat_id ON message_buffer(chat_id);

-- ============================================
-- 2. TASKS TABLE
-- Quản lý công việc (To-do)
-- ============================================
CREATE TABLE IF NOT EXISTS tasks (
    id SERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    priority VARCHAR(20) DEFAULT 'medium',  -- low, medium, high, urgent
    status VARCHAR(50) DEFAULT 'pending',   -- pending, in_progress, done, cancelled
    deadline TIMESTAMP,
    tags TEXT[],
    related_customer_id INTEGER,
    related_order_id INTEGER,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    completed_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
CREATE INDEX IF NOT EXISTS idx_tasks_deadline ON tasks(deadline);

-- ============================================
-- 3. NOTES TABLE
-- Ghi chú nhanh
-- ============================================
CREATE TABLE IF NOT EXISTS notes (
    id SERIAL PRIMARY KEY,
    content TEXT NOT NULL,
    tags TEXT[],
    related_customer_id INTEGER,
    related_order_id INTEGER,
    is_pinned BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notes_created ON notes(created_at DESC);

-- ============================================
-- 4. CUSTOMERS TABLE
-- Thông tin khách hàng
-- ============================================
CREATE TABLE IF NOT EXISTS customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    phone VARCHAR(50),
    email VARCHAR(200),
    address TEXT,
    zalo_id VARCHAR(100),
    tags TEXT[],
    notes TEXT,
    preferences JSONB DEFAULT '{}',
    total_orders INTEGER DEFAULT 0,
    total_spent DECIMAL(15,2) DEFAULT 0,
    last_contact_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_customers_name ON customers(name);
CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone);

-- ============================================
-- 5. ORDERS TABLE
-- Đơn hàng
-- ============================================
CREATE TABLE IF NOT EXISTS orders (
    id SERIAL PRIMARY KEY,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    customer_id INTEGER REFERENCES customers(id),
    quote_id INTEGER,
    customer_name VARCHAR(200),
    customer_phone VARCHAR(50),
    customer_address TEXT,
    status VARCHAR(50) DEFAULT 'pending',
    -- pending, confirmed, deposited, manufacturing, delivering, completed, cancelled
    items JSONB,
    total_amount DECIMAL(15,2),
    deposit_amount DECIMAL(15,2) DEFAULT 0,
    paid_amount DECIMAL(15,2) DEFAULT 0,
    deadline TIMESTAMP,
    notes TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    completed_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_customer ON orders(customer_id);

-- ============================================
-- 6. REMINDERS TABLE
-- Nhắc nhở
-- ============================================
CREATE TABLE IF NOT EXISTS reminders (
    id SERIAL PRIMARY KEY,
    message TEXT NOT NULL,
    remind_at TIMESTAMP NOT NULL,
    type VARCHAR(50) DEFAULT 'custom',  -- custom, task_deadline, order_deadline
    related_task_id INTEGER,
    related_order_id INTEGER,
    status VARCHAR(50) DEFAULT 'pending',  -- pending, sent, cancelled
    sent_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reminders_status_time ON reminders(status, remind_at);

-- ============================================
-- 7. QUOTE HISTORY TABLE
-- Lịch sử báo giá
-- ============================================
CREATE TABLE IF NOT EXISTS quote_history (
    id SERIAL PRIMARY KEY,
    quote_number VARCHAR(50) UNIQUE NOT NULL,
    customer_id INTEGER REFERENCES customers(id),
    customer_name VARCHAR(200),
    customer_phone VARCHAR(50),
    customer_address TEXT,
    items JSONB,
    subtotal DECIMAL(15,2),
    profit DECIMAL(15,2),
    profit_percent DECIMAL(5,2) DEFAULT 25,
    price_before_vat DECIMAL(15,2),
    vat DECIMAL(15,2),
    total_amount DECIMAL(15,2),
    pdf_url TEXT,
    image_url TEXT,
    status VARCHAR(50) DEFAULT 'pending',  -- pending, sent, confirmed, rejected, converted
    converted_order_id INTEGER,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_quotes_status ON quote_history(status);
CREATE INDEX IF NOT EXISTS idx_quotes_customer ON quote_history(customer_id);

-- ============================================
-- 8. CHAT SESSIONS TABLE
-- Lưu context conversation
-- ============================================
CREATE TABLE IF NOT EXISTS chat_sessions (
    id SERIAL PRIMARY KEY,
    chat_id VARCHAR(100) UNIQUE NOT NULL,
    user_name VARCHAR(200),
    current_context JSONB DEFAULT '{}',
    last_images TEXT[],
    last_documents JSONB DEFAULT '[]',
    last_active_at TIMESTAMP DEFAULT NOW(),
    created_at TIMESTAMP DEFAULT NOW()
);

-- ============================================
-- 9. LEARNING MEMORY TABLE
-- Kiến thức AI đã học (backup từ Pinecone)
-- ============================================
CREATE TABLE IF NOT EXISTS learning_memory (
    id SERIAL PRIMARY KEY,
    content TEXT NOT NULL,
    category VARCHAR(50),  -- price, material, product, policy, preference, correction
    type VARCHAR(50),      -- knowledge, preference, correction
    wrong_value TEXT,      -- Cho correction
    correct_value TEXT,    -- Cho correction
    source VARCHAR(100) DEFAULT 'user_input',
    created_at TIMESTAMP DEFAULT NOW()
);

-- ============================================
-- 10. AGENT LOGS TABLE
-- Logging
-- ============================================
CREATE TABLE IF NOT EXISTS agent_logs (
    id SERIAL PRIMARY KEY,
    session_id VARCHAR(100),
    chat_id VARCHAR(100),
    log_type VARCHAR(50) DEFAULT 'info',
    component VARCHAR(100),
    message TEXT,
    data JSONB,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_logs_created ON agent_logs(created_at DESC);

-- ============================================
-- FUNCTIONS
-- ============================================

-- Function: Get pending messages for processing
CREATE OR REPLACE FUNCTION get_pending_messages(p_limit INTEGER DEFAULT 5)
RETURNS TABLE(
    id INTEGER,
    chat_id VARCHAR,
    user_name VARCHAR,
    type VARCHAR,
    content TEXT,
    attachments JSONB,
    created_at TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        mb.id, mb.chat_id, mb.user_name, mb.type, 
        mb.content, mb.attachments, mb.created_at
    FROM message_buffer mb
    WHERE mb.status = 'pending'
      AND mb.created_at < NOW() - INTERVAL '3 seconds'
    ORDER BY mb.created_at ASC
    LIMIT p_limit
    FOR UPDATE SKIP LOCKED;
END;
$$ LANGUAGE plpgsql;

-- Function: Mark message as processing
CREATE OR REPLACE FUNCTION mark_message_processing(p_id INTEGER)
RETURNS BOOLEAN AS $$
BEGIN
    UPDATE message_buffer
    SET status = 'processing'
    WHERE id = p_id AND status = 'pending';
    RETURN FOUND;
END;
$$ LANGUAGE plpgsql;

-- Function: Mark message as completed
CREATE OR REPLACE FUNCTION mark_message_completed(p_id INTEGER)
RETURNS BOOLEAN AS $$
BEGIN
    UPDATE message_buffer
    SET status = 'completed', processed_at = NOW()
    WHERE id = p_id;
    RETURN FOUND;
END;
$$ LANGUAGE plpgsql;

-- Function: Generate quote number
CREATE OR REPLACE FUNCTION generate_quote_number()
RETURNS VARCHAR AS $$
DECLARE
    v_date VARCHAR;
    v_seq INTEGER;
BEGIN
    v_date := TO_CHAR(NOW(), 'YYYYMMDD');
    
    SELECT COALESCE(MAX(
        CAST(SUBSTRING(quote_number FROM 'BG-' || v_date || '-(\d+)$') AS INTEGER)
    ), 0) + 1 INTO v_seq
    FROM quote_history
    WHERE quote_number LIKE 'BG-' || v_date || '-%';
    
    RETURN 'BG-' || v_date || '-' || LPAD(v_seq::TEXT, 3, '0');
END;
$$ LANGUAGE plpgsql;

-- Function: Generate order number
CREATE OR REPLACE FUNCTION generate_order_number()
RETURNS VARCHAR AS $$
DECLARE
    v_date VARCHAR;
    v_seq INTEGER;
BEGIN
    v_date := TO_CHAR(NOW(), 'YYYYMMDD');
    
    SELECT COALESCE(MAX(
        CAST(SUBSTRING(order_number FROM 'DH-' || v_date || '-(\d+)$') AS INTEGER)
    ), 0) + 1 INTO v_seq
    FROM orders
    WHERE order_number LIKE 'DH-' || v_date || '-%';
    
    RETURN 'DH-' || v_date || '-' || LPAD(v_seq::TEXT, 3, '0');
END;
$$ LANGUAGE plpgsql;

-- Function: Get pending reminders
CREATE OR REPLACE FUNCTION get_pending_reminders()
RETURNS TABLE(
    id INTEGER,
    message TEXT,
    remind_at TIMESTAMP,
    type VARCHAR,
    related_task_id INTEGER,
    related_order_id INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        r.id, r.message, r.remind_at, r.type,
        r.related_task_id, r.related_order_id
    FROM reminders r
    WHERE r.status = 'pending'
      AND r.remind_at <= NOW()
    ORDER BY r.remind_at ASC;
END;
$$ LANGUAGE plpgsql;

-- Function: Get tasks summary
CREATE OR REPLACE FUNCTION get_tasks_summary()
RETURNS TABLE(
    total_tasks BIGINT,
    pending_tasks BIGINT,
    in_progress_tasks BIGINT,
    done_today BIGINT,
    overdue_tasks BIGINT,
    high_priority_pending BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(*),
        COUNT(*) FILTER (WHERE status = 'pending'),
        COUNT(*) FILTER (WHERE status = 'in_progress'),
        COUNT(*) FILTER (WHERE status = 'done' AND completed_at::DATE = CURRENT_DATE),
        COUNT(*) FILTER (WHERE status IN ('pending', 'in_progress') AND deadline < NOW()),
        COUNT(*) FILTER (WHERE status = 'pending' AND priority IN ('high', 'urgent'))
    FROM tasks;
END;
$$ LANGUAGE plpgsql;

-- Function: Get weekly report
CREATE OR REPLACE FUNCTION get_weekly_report()
RETURNS TABLE(
    total_quotes BIGINT,
    total_orders BIGINT,
    total_revenue DECIMAL,
    completed_orders BIGINT,
    new_customers BIGINT
) AS $$
DECLARE
    week_start TIMESTAMP := DATE_TRUNC('week', NOW());
BEGIN
    RETURN QUERY
    SELECT 
        (SELECT COUNT(*) FROM quote_history WHERE created_at >= week_start),
        (SELECT COUNT(*) FROM orders WHERE created_at >= week_start),
        (SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE created_at >= week_start AND status NOT IN ('cancelled')),
        (SELECT COUNT(*) FROM orders WHERE status = 'completed' AND completed_at >= week_start),
        (SELECT COUNT(*) FROM customers WHERE created_at >= week_start);
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- COMMENTS
-- ============================================
COMMENT ON TABLE message_buffer IS 'Buffer tin nhắn Zalo để gộp xử lý';
COMMENT ON TABLE tasks IS 'Công việc cần làm (To-do)';
COMMENT ON TABLE notes IS 'Ghi chú nhanh';
COMMENT ON TABLE customers IS 'Thông tin khách hàng';
COMMENT ON TABLE orders IS 'Đơn hàng';
COMMENT ON TABLE reminders IS 'Nhắc nhở';
COMMENT ON TABLE quote_history IS 'Lịch sử báo giá';
COMMENT ON TABLE learning_memory IS 'Kiến thức AI đã học';

