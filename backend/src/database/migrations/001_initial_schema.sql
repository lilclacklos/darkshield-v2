-- Initial schema for DarkShield secure messaging platform
-- Implements zero-knowledge architecture and end-to-end encryption

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table - minimal user information for zero-knowledge architecture
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_active TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Security audit fields
    created_by_device_id UUID,
    last_login_ip INET,
    login_count INTEGER DEFAULT 0
);

-- Devices table - stores device registration information
CREATE TABLE IF NOT EXISTS devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_type VARCHAR(50) NOT NULL, -- mobile, desktop, web, server
    platform VARCHAR(50) NOT NULL, -- ios, android, windows, macos, linux, web
    public_key BYTEA NOT NULL, -- Ed25519 public key
    device_info JSONB, -- Optional device metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_seen TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Security fields
    attestation_data BYTEA, -- Device attestation
    device_fingerprint VARCHAR(64), -- SHA-256 hash for device identification
    
    -- Unique constraint per user
    UNIQUE(user_id, device_fingerprint)
);

-- One-time prekeys for X3DH key exchange
CREATE TABLE IF NOT EXISTS one_time_prekeys (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    key_id BYTEA NOT NULL,
    public_key BYTEA NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    used_at TIMESTAMP WITH TIME ZONE,
    is_used BOOLEAN DEFAULT FALSE,
    
    -- Ensure uniqueness per device
    UNIQUE(device_id, key_id)
);

-- Messages table - stores only encrypted content
CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sender_id UUID NOT NULL REFERENCES users(id),
    recipient_id UUID NOT NULL REFERENCES users(id),
    encrypted_payload BYTEA NOT NULL, -- End-to-end encrypted content
    message_type VARCHAR(20) NOT NULL DEFAULT 'text',
    metadata JSONB, -- Non-sensitive metadata only
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    delivered_at TIMESTAMP WITH TIME ZONE,
    read_at TIMESTAMP WITH TIME ZONE,
    expires_at TIMESTAMP WITH TIME ZONE, -- For self-destructing messages
    
    -- Message routing information
    sender_device_id UUID REFERENCES devices(id),
    recipient_device_id UUID REFERENCES devices(id),
    
    -- Security fields
    message_hash VARCHAR(64) UNIQUE, -- SHA-256 for deduplication
    encryption_algorithm VARCHAR(50) DEFAULT 'aes256gcm',
    compression_algorithm VARCHAR(20) DEFAULT 'none'
);

-- Message delivery receipts
CREATE TABLE IF NOT EXISTS delivery_receipts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    receipt_type VARCHAR(20) NOT NULL, -- delivered, read, failed
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Ensure one receipt per message-device-type combination
    UNIQUE(message_id, device_id, receipt_type)
);

-- Key exchange sessions for double ratchet
CREATE TABLE IF NOT EXISTS key_exchange_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id VARCHAR(64) NOT NULL UNIQUE, -- External session identifier
    initiator_id UUID NOT NULL REFERENCES users(id),
    responder_id UUID NOT NULL REFERENCES users(id),
    shared_secret BYTEA NOT NULL, -- Encrypted at rest
    root_key BYTEA, -- Current root key (encrypted)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_used TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE
);

-- Ratchet chain keys (encrypted storage)
CREATE TABLE IF NOT EXISTS ratchet_chains (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES key_exchange_sessions(id) ON DELETE CASCADE,
    chain_type VARCHAR(20) NOT NULL, -- sending, receiving
    chain_key BYTEA NOT NULL, -- Encrypted chain key
    message_number INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_used TIMESTAMP WITH TIME ZONE,
    
    -- Ensure one chain per type per session
    UNIQUE(session_id, chain_type)
);

-- Rate limiting for API endpoints
CREATE TABLE IF NOT EXISTS rate_limits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    identifier VARCHAR(255) NOT NULL, -- IP address, device ID, or user ID
    endpoint VARCHAR(100) NOT NULL,
    request_count INTEGER NOT NULL DEFAULT 1,
    window_start TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    window_duration INTEGER NOT NULL DEFAULT 60, -- seconds
    
    -- Unique constraint for rate limiting
    UNIQUE(identifier, endpoint, window_start)
);

-- Security audit log
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    device_id UUID REFERENCES devices(id),
    event_type VARCHAR(50) NOT NULL, -- login, message_sent, key_exchange, etc.
    event_data JSONB, -- Event-specific data
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Security fields
    risk_score INTEGER DEFAULT 0, -- 0-100 risk assessment
    requires_review BOOLEAN DEFAULT FALSE
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_devices_user_id ON devices(user_id);
CREATE INDEX IF NOT EXISTS idx_devices_fingerprint ON devices(device_fingerprint);
CREATE INDEX IF NOT EXISTS idx_messages_sender ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_recipient ON messages(recipient_id);
CREATE INDEX IF NOT EXISTS idx_messages_created ON messages(created_at);
CREATE INDEX IF NOT EXISTS idx_messages_hash ON messages(message_hash);
CREATE INDEX IF NOT EXISTS idx_one_time_keys_device ON one_time_prekeys(device_id);
CREATE INDEX IF NOT EXISTS idx_one_time_keys_unused ON one_time_prekeys(is_used, created_at);
CREATE INDEX IF NOT EXISTS idx_audit_logs_user ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_timestamp ON audit_logs(timestamp);
CREATE INDEX IF NOT EXISTS idx_rate_limits_identifier ON rate_limits(identifier, endpoint, window_start);

-- Row Level Security (RLS) for tenant isolation
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- RLS Policies (basic example - should be customized for actual security model)
CREATE POLICY user_isolation ON users
    FOR ALL TO authenticated_role
    USING (id = current_setting('app.current_user_id')::UUID);

-- Function to update last_active timestamp
CREATE OR REPLACE FUNCTION update_last_active()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_active = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to automatically update last_active
CREATE TRIGGER trigger_update_user_last_active
    BEFORE UPDATE ON users
    FOR EACH ROW
    WHEN (OLD.last_active IS DISTINCT FROM NEW.last_active OR NEW.last_active IS NULL)
    EXECUTE FUNCTION update_last_active();

-- Function to clean up expired messages
CREATE OR REPLACE FUNCTION cleanup_expired_messages()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM messages 
    WHERE expires_at IS NOT NULL AND expires_at < NOW();
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Function to clean up old one-time prekeys
CREATE OR REPLACE FUNCTION cleanup_old_prekeys()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM one_time_prekeys 
    WHERE created_at < NOW() - INTERVAL '7 days' OR is_used = TRUE;
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;