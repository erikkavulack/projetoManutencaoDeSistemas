-- ============================================================
--  LimpaTudo – Script MySQL
-- ============================================================

-- 1. Criação do Banco de Dados
CREATE DATABASE IF NOT EXISTS limpatudo_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE limpatudo_db;

-- ============================================================
--  2. Tabela de Usuários
-- ============================================================
CREATE TABLE usuarios (
    id            INT AUTO_INCREMENT,
    nome          VARCHAR(150)  NOT NULL,
    email         VARCHAR(200)  NOT NULL,
    telefone      VARCHAR(20)   NULL,
    endereco      VARCHAR(300)  NULL,
    cidade        VARCHAR(100)  NULL,
    senha_hash    VARCHAR(255)  NOT NULL,
    tipo          ENUM('cliente', 'prestador') NOT NULL,
    criado_em     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_usuario_email (email)
) ENGINE=InnoDB;

-- ============================================================
--  3. Tabela de Serviços (cadastrado pelo prestador)
-- ============================================================
CREATE TABLE servicos (
    id            INT AUTO_INCREMENT,
    prestador_id  INT           NOT NULL,
    preco         DECIMAL(10,2) NOT NULL,
    descricao     TEXT          NULL,
    horario       VARCHAR(200)  NULL,
    criado_em     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_servicos_prestador FOREIGN KEY (prestador_id)
        REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
--  4. Tabela de Contratações
-- ============================================================
CREATE TABLE contratacoes (
    id                   INT AUTO_INCREMENT,
    cliente_id           INT         NOT NULL,
    prestador_id         INT         NOT NULL,
    servico_id           INT         NULL,
    data_servico         DATETIME    NOT NULL,
    status               ENUM('pendente', 'confirmado', 'concluido', 'cancelado') NOT NULL DEFAULT 'pendente',
    cancelado_por        ENUM('cliente', 'prestador') NULL,
    motivo_cancelamento  TEXT        NULL,
    criado_em            TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em        TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_contratacoes_cliente   FOREIGN KEY (cliente_id)   REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_contratacoes_prestador FOREIGN KEY (prestador_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_contratacoes_servico   FOREIGN KEY (servico_id)   REFERENCES servicos  (id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
--  5. Tabela de Histórico de Contratações
-- ============================================================
CREATE TABLE historico_contratacoes (
    id              INT AUTO_INCREMENT,
    contratacao_id  INT         NOT NULL,
    status_anterior VARCHAR(20) NULL,
    status_novo     VARCHAR(20) NULL,
    alterado_por    VARCHAR(20) NULL,
    observacao      TEXT        NULL,
    criado_em       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_historico_contratacao FOREIGN KEY (contratacao_id)
        REFERENCES contratacoes (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
--  6. Índices de Performance
-- ============================================================
CREATE INDEX idx_usuarios_tipo      ON usuarios     (tipo);
CREATE INDEX idx_usuarios_cidade    ON usuarios     (cidade);
CREATE INDEX idx_servicos_prestador ON servicos     (prestador_id);
CREATE INDEX idx_cont_cliente       ON contratacoes (cliente_id);
CREATE INDEX idx_cont_prestador     ON contratacoes (prestador_id);
CREATE INDEX idx_cont_status        ON contratacoes (status);

-- ============================================================
--  7. Trigger – registra histórico ao mudar status
-- ============================================================
DELIMITER $$

CREATE TRIGGER trg_historico_status
AFTER UPDATE ON contratacoes
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO historico_contratacoes (contratacao_id, status_anterior, status_novo, alterado_por)
        VALUES (NEW.id, OLD.status, NEW.status, NEW.cancelado_por);
    END IF;
END$$

DELIMITER ;

-- ============================================================
--  8. Views úteis
-- ============================================================

-- Lista de prestadores com média de preço (tela inicial)
CREATE OR REPLACE VIEW vw_prestadores AS
SELECT
    u.id,
    u.nome,
    u.email,
    u.telefone,
    u.cidade,
    u.endereco,
    ROUND(AVG(s.preco), 2)          AS media_preco,
    GROUP_CONCAT(s.descricao SEPARATOR ' | ') AS descricoes,
    GROUP_CONCAT(s.horario   SEPARATOR ' | ') AS horarios
FROM usuarios u
JOIN servicos s ON s.prestador_id = u.id
WHERE u.tipo = 'prestador'
GROUP BY u.id, u.nome, u.email, u.telefone, u.cidade, u.endereco;

-- Histórico do cliente
CREATE OR REPLACE VIEW vw_historico_cliente AS
SELECT
    c.id                AS contratacao_id,
    cl.nome             AS cliente,
    pr.nome             AS prestador,
    pr.telefone         AS telefone_prestador,
    s.descricao         AS servico,
    s.preco,
    c.data_servico,
    c.status,
    c.criado_em
FROM contratacoes c
JOIN usuarios  cl ON cl.id = c.cliente_id
JOIN usuarios  pr ON pr.id = c.prestador_id
LEFT JOIN servicos s  ON s.id  = c.servico_id;

-- ============================================================
--  9. Dados de Exemplo (seed)
--     Senhas: todas são "senha123" em bcrypt
-- ============================================================
INSERT INTO usuarios (nome, email, telefone, endereco, cidade, senha_hash, tipo) VALUES
('Ana Souza',      'ana@gmail.com',      '(48) 99123-4567', 'Rua das Flores, 42',     'Florianópolis', '$2b$10$HASH_AQUI_1', 'cliente'),
('Beatriz Lima',   'bia@yahoo.com',      '(48) 99333-0011', 'Rua Lauro Linhares, 12', 'Florianópolis', '$2b$10$HASH_AQUI_2', 'cliente'),
('Fernanda Costa', 'fe.costa@email.com', '(48) 99500-4422', 'Av. das Rendeiras, 300', 'São José',      '$2b$10$HASH_AQUI_3', 'cliente'),
('Carlos Mendes',  'carlos@email.com',   '(48) 98765-1234', 'Av. Beira Mar, 200',     'São José',      '$2b$10$HASH_AQUI_4', 'prestador'),
('Roberto Alves',  'roberto@gmail.com',  '(48) 98811-2233', 'Rua XV de Novembro, 88', 'Palhoça',       '$2b$10$HASH_AQUI_5', 'prestador');

INSERT INTO servicos (prestador_id, preco, descricao, horario) VALUES
(4, 80.00, 'Limpeza residencial completa', 'Seg-Sex 8h-18h'),
(5, 65.00, 'Limpeza e organização',        'Ter-Sáb 9h-17h');

INSERT INTO contratacoes (cliente_id, prestador_id, servico_id, data_servico, status) VALUES
(1, 4, 1, DATE_ADD(NOW(), INTERVAL 5 DAY), 'pendente'),
(2, 5, 2, DATE_ADD(NOW(), INTERVAL 2 DAY), 'confirmado');

-- Verificar tabelas criadas
SHOW TABLES;
SELECT * FROM usuarios;
SELECT * FROM servicos;
SELECT * FROM contratacoes;