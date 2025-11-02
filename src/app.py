"""
UniFIAP Pay - API de Pagamentos PIX
Sistema de processamento de transações PIX homologado pelo Banco Central
"""

from flask import Flask, request, jsonify
from datetime import datetime
import os
import psycopg2
from psycopg2.extras import RealDictCursor
import uuid
import logging

# Configuração de logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Configurações do banco de dados (via variáveis de ambiente)
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': os.getenv('DB_PORT', '5432'),
    'database': os.getenv('DB_NAME', 'unifiappay'),
    'user': os.getenv('DB_USER', 'pixuser'),
    'password': os.getenv('DB_PASSWORD', 'pixpass123')
}

def get_db_connection():
    """Estabelece conexão com o banco de dados PostgreSQL"""
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        return conn
    except Exception as e:
        logger.error(f"Erro ao conectar ao banco: {str(e)}")
        return None

def init_db():
    """Inicializa o schema do banco de dados"""
    conn = get_db_connection()
    if not conn:
        logger.warning("Banco não disponível, usando modo in-memory")
        return
    
    try:
        cursor = conn.cursor()
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS transactions (
                id UUID PRIMARY KEY,
                pix_key VARCHAR(255) NOT NULL,
                amount DECIMAL(10, 2) NOT NULL,
                description TEXT,
                status VARCHAR(50) NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS audit_log (
                id SERIAL PRIMARY KEY,
                transaction_id UUID,
                action VARCHAR(100) NOT NULL,
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                details TEXT
            )
        """)
        
        conn.commit()
        cursor.close()
        conn.close()
        logger.info("Banco de dados inicializado com sucesso")
    except Exception as e:
        logger.error(f"Erro ao inicializar banco: {str(e)}")

@app.route('/health', methods=['GET'])
def health_check():
    """Endpoint de health check"""
    conn = get_db_connection()
    db_status = "healthy" if conn else "degraded"
    if conn:
        conn.close()
    
    return jsonify({
        'status': 'healthy',
        'service': 'UniFIAP Pay API',
        'database': db_status,
        'timestamp': datetime.now().isoformat()
    }), 200

@app.route('/api/v1/pix/payment', methods=['POST'])
def create_pix_payment():
    """
    Cria uma nova transação PIX
    Body: {
        "pix_key": "email@example.com",
        "amount": 100.50,
        "description": "Pagamento de serviço"
    }
    """
    try:
        data = request.get_json()
        
        # Validação básica
        if not data or 'pix_key' not in data or 'amount' not in data:
            return jsonify({
                'error': 'pix_key e amount são obrigatórios'
            }), 400
        
        # Validação de valor
        amount = float(data['amount'])
        if amount <= 0:
            return jsonify({
                'error': 'Valor deve ser maior que zero'
            }), 400
        
        transaction_id = str(uuid.uuid4())
        pix_key = data['pix_key']
        description = data.get('description', '')
        
        conn = get_db_connection()
        if conn:
            try:
                cursor = conn.cursor()
                cursor.execute("""
                    INSERT INTO transactions (id, pix_key, amount, description, status)
                    VALUES (%s, %s, %s, %s, %s)
                """, (transaction_id, pix_key, amount, description, 'PENDING'))
                
                # Auditoria
                cursor.execute("""
                    INSERT INTO audit_log (transaction_id, action, details)
                    VALUES (%s, %s, %s)
                """, (transaction_id, 'CREATE', f'PIX payment created for {pix_key}'))
                
                conn.commit()
                cursor.close()
                conn.close()
            except Exception as e:
                logger.error(f"Erro ao salvar transação: {str(e)}")
        
        logger.info(f"Transação PIX criada: {transaction_id} - {pix_key} - R$ {amount}")
        
        return jsonify({
            'transaction_id': transaction_id,
            'pix_key': pix_key,
            'amount': amount,
            'description': description,
            'status': 'PENDING',
            'created_at': datetime.now().isoformat()
        }), 201
        
    except Exception as e:
        logger.error(f"Erro ao processar pagamento: {str(e)}")
        return jsonify({
            'error': 'Erro ao processar pagamento',
            'details': str(e)
        }), 500

@app.route('/api/v1/pix/payment/<transaction_id>', methods=['GET'])
def get_pix_payment(transaction_id):
    """Consulta status de uma transação PIX"""
    try:
        conn = get_db_connection()
        if not conn:
            return jsonify({
                'error': 'Banco de dados não disponível'
            }), 503
        
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        cursor.execute("""
            SELECT * FROM transactions WHERE id = %s
        """, (transaction_id,))
        
        transaction = cursor.fetchone()
        cursor.close()
        conn.close()
        
        if not transaction:
            return jsonify({
                'error': 'Transação não encontrada'
            }), 404
        
        return jsonify(dict(transaction)), 200
        
    except Exception as e:
        logger.error(f"Erro ao consultar transação: {str(e)}")
        return jsonify({
            'error': 'Erro ao consultar transação'
        }), 500

@app.route('/api/v1/pix/transactions', methods=['GET'])
def list_transactions():
    """Lista todas as transações PIX"""
    try:
        conn = get_db_connection()
        if not conn:
            return jsonify({
                'error': 'Banco de dados não disponível'
            }), 503
        
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        cursor.execute("""
            SELECT * FROM transactions 
            ORDER BY created_at DESC 
            LIMIT 100
        """)
        
        transactions = cursor.fetchall()
        cursor.close()
        conn.close()
        
        return jsonify({
            'transactions': [dict(t) for t in transactions],
            'count': len(transactions)
        }), 200
        
    except Exception as e:
        logger.error(f"Erro ao listar transações: {str(e)}")
        return jsonify({
            'error': 'Erro ao listar transações'
        }), 500

@app.route('/api/v1/audit', methods=['GET'])
def get_audit_logs():
    """Retorna logs de auditoria"""
    try:
        conn = get_db_connection()
        if not conn:
            return jsonify({
                'error': 'Banco de dados não disponível'
            }), 503
        
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        cursor.execute("""
            SELECT * FROM audit_log 
            ORDER BY timestamp DESC 
            LIMIT 100
        """)
        
        logs = cursor.fetchall()
        cursor.close()
        conn.close()
        
        return jsonify({
            'audit_logs': [dict(log) for log in logs],
            'count': len(logs)
        }), 200
        
    except Exception as e:
        logger.error(f"Erro ao consultar auditoria: {str(e)}")
        return jsonify({
            'error': 'Erro ao consultar auditoria'
        }), 500

if __name__ == '__main__':
    logger.info("Iniciando UniFIAP Pay API...")
    init_db()
    port = int(os.getenv('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=False)
