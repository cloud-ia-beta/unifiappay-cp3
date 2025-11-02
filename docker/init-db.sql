-- Script de inicialização do banco de dados UniFIAP Pay
-- Executado automaticamente na primeira inicialização do container PostgreSQL

-- Criar extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Criar tabela de transações PIX
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pix_key VARCHAR(255) NOT NULL,
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    description TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Criar tabela de auditoria
CREATE TABLE IF NOT EXISTS audit_log (
    id SERIAL PRIMARY KEY,
    transaction_id UUID REFERENCES transactions(id),
    action VARCHAR(100) NOT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    details TEXT,
    user_agent TEXT,
    ip_address INET
);

-- Criar índices para performance
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status);
CREATE INDEX IF NOT EXISTS idx_transactions_created_at ON transactions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_transaction_id ON audit_log(transaction_id);
CREATE INDEX IF NOT EXISTS idx_audit_timestamp ON audit_log(timestamp DESC);

-- Criar função para atualizar timestamp automaticamente
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Criar trigger para atualizar updated_at
CREATE TRIGGER update_transactions_updated_at 
    BEFORE UPDATE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Inserir dados de exemplo para testes
INSERT INTO transactions (id, pix_key, amount, description, status) VALUES
    (uuid_generate_v4(), 'teste@unifiappay.com.br', 150.00, 'Pagamento de teste 1', 'COMPLETED'),
    (uuid_generate_v4(), '+5511999887766', 250.50, 'Pagamento de teste 2', 'PENDING'),
    (uuid_generate_v4(), '12345678900', 99.99, 'Pagamento de teste 3', 'COMPLETED');

-- Registrar inicialização no log de auditoria
INSERT INTO audit_log (action, details) VALUES
    ('DATABASE_INIT', 'Banco de dados UniFIAP Pay inicializado com sucesso');

-- Conceder permissões
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO pixuser;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO pixuser;
