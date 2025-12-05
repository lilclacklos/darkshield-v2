-- DarkShield PostgreSQL Database Initialization Script
-- This script sets up the database schema for the DarkShield messaging platform

-- Create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Create custom types
CREATE TYPE device_type AS ENUM ('mobile', 'desktop', 'web');
CREATE TYPE message_type AS ENUM ('text', 'image', 'file', 'voice');
CREATE TYPE user_status AS ENUM ('active', 'inactive', 'suspended');

-- Users table - stores blinded identity fingerprints
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    identity_fingerprint BYTEA NOT NULL UNIQUE, -- Blinded identity fingerprint
    public_key BYTEA NOT NULL, -- User's public key
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status user_status DEFAULT 'active',
    metadata JSONB DEFAULT '{}', -- Padded metadata
    CONSTRAINT users_identity_fingerprint_check CHECK (length(identity_fingerprint) = 32)
);

-- Devices table - stores device attestations
CREATE TABLE devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_fingerprint BYTEA NOT NULL UNIQUE, -- Device-specific fingerprint
    device_type device_type NOT NULL,
    signed_pre_key BYTEA NOT NULL, -- Signed pre-key
    one_time_pre_keys BYTEA[], -- Array of one-time pre-keys
    last_seen TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_active BOOLEAN DEFAULT TRUE,
    attestation_data JSONB DEFAULT '{}', -- Hardware attestation data
    CONSTRAINT devices_fingerprint_check CHECK (length(device_fingerprint) = 32)
);

-- Conversations table - stores conversation metadata
CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_key BYTEA NOT NULL, -- Conversation encryption key (encrypted)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZIME ZONE DEFAULT NOW(),
    metadata JSONB DEFAULT '{}', -- Padded conversation metadata
    is_group BOOLEAN DEFAULT FALSE,
    CONSTRAINT conversations_key_check CHECK (length(conversation_key) >= 32)
);

-- Conversation participants junction table
CREATE TABLE conversation_participants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    role VARCHAR(20) DEFAULT 'member', -- 'admin', 'member'
    is_active BOOLEAN DEFAULT TRUE,
    UNIQUE(conversation_id, user_id)
);

-- Messages table - stores encrypted message envelopes
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    message_type message_type NOT NULL,
    encrypted_content BYTEA NOT NULL, -- Double-ratchet encrypted content
    content_hash BYTEA NOT NULL, -- For integrity verification
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    sequence_number BIGINT NOT NULL, -- For ordering
    metadata JSONB DEFAULT '{}', -- Padded message metadata
    is_deleted BOOLEAN DEFAULT FALSE,
    CONSTRAINT messages_content_hash_check CHECK (length(content_hash) = 32),
    CONSTRAINT messages_sequence_check CHECK (sequence_number >= 0)
);

-- Message delivery receipts
CREATE TABLE delivery_receipts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    delivered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    read_at TIMESTAMP WITH TIME ZONE,
    UNIQUE(message_id, device_id)
);

-- Key service vault - stores encrypted key blobs
CREATE TABLE key_vault (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    key_type VARCHAR(50) NOT NULL, -- 'master', 'conversation', 'device'
    encrypted_key_blob BYTEA NOT NULL, -- Client-encrypted key blob
    key_hash BYTEA NOT NULL UNIQUE, -- For lookup
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    CONSTRAINT key_vault_hash_check CHECK (length(key_hash) = 32)
);

-- Device revocation list
CREATE TABLE device_revocations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    revocation_signature BYTEA NOT NULL, -- Signed revocation proof
    revoked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    reason VARCHAR(255),
    revoked_by_device_id UUID REFERENCES devices(id) -- Device that initiated revocation
);

-- Audit log for security events
CREATE TABLE audit_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    device_id UUID REFERENCES devices(id),
    event_type VARCHAR(100) NOT NULL, -- 'login', 'message_sent', 'device_added', etc.
    event_data JSONB DEFAULT '{}',
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Rate limiting table
CREATE TABLE rate_limits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    identifier VARCHAR(255) NOT NULL, -- IP address, user ID, etc.
    action VARCHAR(100) NOT NULL, -- 'message_send', 'auth_attempt', etc.
    request_count INTEGER DEFAULT 1,
    window_start TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    window_duration INTEGER DEFAULT 3600, -- 1 hour in seconds
    UNIQUE(identifier, action, window_start)
);

-- Create indexes for performance
CREATE INDEX idx_users_identity_fingerprint ON users(identity_fingerprint);
CREATE INDEX idx_devices_user_id ON devices(user_id);
CREATE INDEX idx_devices_device_fingerprint ON devices(device_fingerprint);
CREATE INDEX idx_conversation_participants_conversation_id ON conversation_participants(conversation_id);
CREATE INDEX idx_conversation_participants_user_id ON conversation_participants(user_id);
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX idx_messages_sender_device_id ON messages(sender_device_id);
CREATE INDEX idx_messages_timestamp ON messages(timestamp);
CREATE INDEX idx_delivery_receipts_message_id ON delivery_receipts(message_id);
CREATE INDEX idx_delivery_receipts_device_id ON delivery_receipts(device_id);
CREATE INDEX idx_key_vault_user_id ON key_vault(user_id);
CREATE INDEX idx_key_vault_key_hash ON key_vault(key_hash);
CREATE INDEX idx_audit_log_user_id ON audit_log(user_id);
CREATE INDEX idx_audit_log_timestamp ON audit_log(timestamp);
CREATE INDEX idx_rate_limits_identifier_action ON rate_limits(identifier, action);

-- Create row-level security policies
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE delivery_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE key_vault ENABLE ROW LEVEL SECURITY;

-- Security policies (simplified - in production, these would be more sophisticated)
CREATE POLICY users_policy ON users FOR ALL TO darkshield_app USING (true);
CREATE POLICY devices_policy ON devices FOR ALL TO darkshield_app USING (true);
CREATE POLICY conversations_policy ON conversations FOR ALL TO darkshield_app USING (true);
CREATE POLICY conversation_participants_policy ON conversation_participants FOR ALL TO darkshield_app USING (true);
CREATE POLICY messages_policy ON messages FOR ALL TO darkshield_app USING (true);
CREATE POLICY delivery_receipts_policy ON delivery_receipts FOR ALL TO darkshield_app USING (true);
CREATE POLICY key_vault_policy ON key_vault FOR ALL TO darkshield_app USING (true);

-- Create functions for automated tasks
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_conversations_updated_at BEFORE UPDATE ON conversations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to clean up expired rate limits
CREATE OR REPLACE FUNCTION cleanup_expired_rate_limits()
RETURNS void AS $$
BEGIN
    DELETE FROM rate_limits 
    WHERE window_start + window_duration * INTERVAL '1 second' < NOW();
END;
$$ LANGUAGE plpgsql;

-- Function to clean up old audit logs (keep 90 days)
CREATE OR REPLACE FUNCTION cleanup_old_audit_logs()
RETURNS void AS $$
BEGIN
    DELETE FROM audit_log 
    WHERE timestamp < NOW() - INTERVAL '90 days';
END;
$$ LANGUAGE plpgsql;

-- Create the application user
CREATE USER darkshield_app WITH PASSWORD 'changeme_in_production';
GRANT CONNECT ON DATABASE darkshield TO darkshield_app;
GRANT USAGE ON SCHEMA public TO darkshield_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO darkshield_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO darkshield_app;

-- Set default privileges for future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO darkshield_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO darkshield_app;

-- Create initial admin user (this would be done through the application in production)
-- This is just an example - in reality, users would be created through the registration flow
INSERT INTO users (identity_fingerprint, public_key) 
VALUES (
    decode('00000000000000000000000000000000', 'hex'), -- Example fingerprint
    decode('0000000000000000000000000000000000000000000000000000000000000000', 'hex') -- Example public key
);

-- Create scheduled jobs (requires pg_cron extension)
-- SELECT cron.schedule('cleanup-rate-limits', '0 */6 * * *', 'SELECT cleanup_expired_rate_limits();');
-- SELECT cron.schedule('cleanup-audit-logs', '0 2 * * *', 'SELECT cleanup_old_audit_logs();');

COMMIT;