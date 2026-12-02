-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 3a) Criação do esquema com as restrições modeladas
-- SGBD: PostgreSQL
-- =====================================================================

DROP SCHEMA IF EXISTS sec CASCADE;
CREATE SCHEMA sec;
SET search_path TO sec;

-- ---------------------------------------------------------------------
-- EMPRESA
-- ---------------------------------------------------------------------
CREATE TABLE empresa (
    cnpj CHAR(14)      PRIMARY KEY,
    nome VARCHAR(100)  NOT NULL,
    CONSTRAINT ck_empresa_cnpj CHECK (cnpj ~ '^[0-9]{14}$')
);

-- Atributo multivalorado "tipo de participação" (uma empresa tem 1 ou mais)
CREATE TABLE empresa_participacao (
    cnpj CHAR(14)     NOT NULL,
    tipo VARCHAR(25)  NOT NULL,
    CONSTRAINT pk_empresa_participacao PRIMARY KEY (cnpj, tipo),
    CONSTRAINT fk_participacao_empresa FOREIGN KEY (cnpj)
        REFERENCES empresa (cnpj) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_participacao_tipo CHECK (tipo IN
        ('organizadora', 'promotora', 'patrocinadora', 'prestadora de servicos'))
);

-- Dados do patrocínio (só para empresas que participam como patrocinadora).
-- A coluna "tipo" fixa em 'patrocinadora' + FK composta garante que só
-- uma empresa com esse tipo de participação pode ter patrocínio.
CREATE TABLE patrocinio (
    cnpj   CHAR(14)       PRIMARY KEY,
    tipo   VARCHAR(25)    NOT NULL DEFAULT 'patrocinadora',
    valor  NUMERIC(10,2)  NOT NULL,
    estado VARCHAR(10)    NOT NULL DEFAULT 'previsto',
    CONSTRAINT ck_patrocinio_tipo   CHECK (tipo = 'patrocinadora'),
    CONSTRAINT ck_patrocinio_valor  CHECK (valor > 0),
    CONSTRAINT ck_patrocinio_estado CHECK (estado IN ('previsto', 'liberado')),
    CONSTRAINT fk_patrocinio_participacao FOREIGN KEY (cnpj, tipo)
        REFERENCES empresa_participacao (cnpj, tipo)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- PESSOA (especialização total e disjunta: estudante OU profissional)
-- ---------------------------------------------------------------------
CREATE TABLE pessoa (
    cpf            CHAR(11)      PRIMARY KEY,
    nome           VARCHAR(100)  NOT NULL,
    tipo           VARCHAR(12)   NOT NULL,
    cnpj_empresa   CHAR(14),                 -- associação opcional a uma empresa
    data_pagamento DATE,                     -- NULL = ainda não pagou
    CONSTRAINT ck_pessoa_cpf  CHECK (cpf ~ '^[0-9]{11}$'),
    CONSTRAINT ck_pessoa_tipo CHECK (tipo IN ('estudante', 'profissional')),
    CONSTRAINT uq_pessoa_cpf_tipo UNIQUE (cpf, tipo),   -- usada pela FK de SERVICO
    CONSTRAINT fk_pessoa_empresa FOREIGN KEY (cnpj_empresa)
        REFERENCES empresa (cnpj) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- TAREFA (auto-relacionamento: tarefa / subtarefa)
-- ---------------------------------------------------------------------
CREATE TABLE tarefa (
    id_tarefa       SERIAL        PRIMARY KEY,
    descricao       VARCHAR(200)  NOT NULL,
    valor_inscricao NUMERIC(8,2)  NOT NULL DEFAULT 0,
    cpf_responsavel CHAR(11)      NOT NULL,
    id_tarefa_pai   INTEGER,                 -- NULL = tarefa de nível mais alto
    CONSTRAINT ck_tarefa_valor CHECK (valor_inscricao >= 0),
    CONSTRAINT ck_tarefa_pai   CHECK (id_tarefa_pai <> id_tarefa),
    CONSTRAINT fk_tarefa_responsavel FOREIGN KEY (cpf_responsavel)
        REFERENCES pessoa (cpf) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_tarefa_pai FOREIGN KEY (id_tarefa_pai)
        REFERENCES tarefa (id_tarefa) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Pessoa se inscreve em várias tarefas (N:M)
CREATE TABLE inscricao (
    cpf            CHAR(11)  NOT NULL,
    id_tarefa      INTEGER   NOT NULL,
    data_inscricao DATE      NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_inscricao PRIMARY KEY (cpf, id_tarefa),
    CONSTRAINT fk_inscricao_pessoa FOREIGN KEY (cpf)
        REFERENCES pessoa (cpf) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_inscricao_tarefa FOREIGN KEY (id_tarefa)
        REFERENCES tarefa (id_tarefa) ON DELETE CASCADE ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- SERVICO
-- Responsável: OU empresa prestadora de serviços OU pessoa profissional.
-- As colunas fixas tipo_empresa / tipo_pessoa + FKs compostas garantem
-- que a empresa é prestadora e que a pessoa é profissional.
-- ---------------------------------------------------------------------
CREATE TABLE servico (
    id_servico       SERIAL         PRIMARY KEY,
    descricao        VARCHAR(200)   NOT NULL,
    custo            NUMERIC(10,2)  NOT NULL,
    estado           VARCHAR(12)    NOT NULL DEFAULT 'previsto',
    cnpj_prestadora  CHAR(14),
    tipo_empresa     VARCHAR(25)    NOT NULL DEFAULT 'prestadora de servicos',
    cpf_profissional CHAR(11),
    tipo_pessoa      VARCHAR(12)    NOT NULL DEFAULT 'profissional',
    CONSTRAINT ck_servico_custo  CHECK (custo >= 0),
    CONSTRAINT ck_servico_estado CHECK (estado IN
        ('previsto', 'contratado', 'executado', 'pago')),
    CONSTRAINT ck_servico_tipo_empresa CHECK (tipo_empresa = 'prestadora de servicos'),
    CONSTRAINT ck_servico_tipo_pessoa  CHECK (tipo_pessoa = 'profissional'),
    -- exatamente um responsável (empresa XOR profissional)
    CONSTRAINT ck_servico_um_responsavel CHECK (
        (cnpj_prestadora IS NOT NULL AND cpf_profissional IS NULL) OR
        (cnpj_prestadora IS NULL     AND cpf_profissional IS NOT NULL)),
    CONSTRAINT fk_servico_prestadora FOREIGN KEY (cnpj_prestadora, tipo_empresa)
        REFERENCES empresa_participacao (cnpj, tipo)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_servico_profissional FOREIGN KEY (cpf_profissional, tipo_pessoa)
        REFERENCES pessoa (cpf, tipo)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- Restrição "toda empresa tem 1 ou mais tipos de participação".
-- Não dá para expressar com CHECK/FK, então usamos um gatilho de
-- restrição adiado (verificado no COMMIT). Assim é possível inserir a
-- empresa e seus tipos na mesma transação.
-- ---------------------------------------------------------------------
CREATE FUNCTION verifica_empresa_tem_participacao() RETURNS trigger AS $$
DECLARE
    v_cnpj CHAR(14);
BEGIN
    IF TG_TABLE_NAME = 'empresa' THEN
        v_cnpj := NEW.cnpj;
    ELSE
        v_cnpj := OLD.cnpj;
    END IF;

    IF EXISTS (SELECT 1 FROM empresa WHERE cnpj = v_cnpj)
       AND NOT EXISTS (SELECT 1 FROM empresa_participacao WHERE cnpj = v_cnpj) THEN
        RAISE EXCEPTION 'Empresa % deve ter pelo menos um tipo de participação', v_cnpj;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tg_empresa_tem_participacao
    AFTER INSERT ON empresa
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION verifica_empresa_tem_participacao();

CREATE CONSTRAINT TRIGGER tg_participacao_nao_vazia
    AFTER DELETE OR UPDATE ON empresa_participacao
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION verifica_empresa_tem_participacao();

-- ---------------------------------------------------------------------
-- Atributo derivado: custo da participação de uma pessoa (hipótese H3)
-- soma dos valores das tarefas inscritas
--   x 0,5 se for estudante
--   x 1,2 se a data de pagamento for posterior a 31/10/2026
-- ---------------------------------------------------------------------
CREATE FUNCTION custo_participacao(p_cpf CHAR(11)) RETURNS NUMERIC AS $$
    SELECT ROUND(
               COALESCE(SUM(t.valor_inscricao), 0)
             * CASE WHEN p.tipo = 'estudante' THEN 0.5 ELSE 1 END
             * CASE WHEN p.data_pagamento > DATE '2026-10-31' THEN 1.2 ELSE 1 END
           , 2)
      FROM pessoa p
      LEFT JOIN inscricao i ON i.cpf = p.cpf
      LEFT JOIN tarefa    t ON t.id_tarefa = i.id_tarefa
     WHERE p.cpf = p_cpf
     GROUP BY p.tipo, p.data_pagamento;
$$ LANGUAGE sql STABLE;
