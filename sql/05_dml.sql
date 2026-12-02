-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 5) SQL/DML - Atualizações
-- Os itens 5d, 5e e 5f rodam dentro de BEGIN ... ROLLBACK, então
-- mostram o efeito e depois desfazem, deixando a base como estava.
-- =====================================================================
SET search_path TO sec;

-- ---------------------------------------------------------------------
-- 5a) Inserção que envolva integridade referencial (FK)
-- ---------------------------------------------------------------------
INSERT INTO inscricao (cpf, id_tarefa, data_inscricao)
VALUES ('10000000001', 11, DATE '2026-10-15');

SELECT * FROM inscricao WHERE cpf = '10000000001';

-- ---------------------------------------------------------------------
-- 5b) Inserção que envolva cláusula CHECK
-- ---------------------------------------------------------------------
INSERT INTO servico (descricao, custo, estado, cnpj_prestadora, cpf_profissional)
VALUES ('Locação de notebooks para minicurso', 1800.00, 'previsto', '55555555000105', NULL);

SELECT * FROM servico WHERE descricao = 'Locação de notebooks para minicurso';

-- ---------------------------------------------------------------------
-- 5c) Inserção de dados em uma tabela a partir de dados em outra tabela
--     (inscreve todos os profissionais na Sessão de pôsteres)
-- ---------------------------------------------------------------------
INSERT INTO inscricao (cpf, id_tarefa, data_inscricao)
SELECT p.cpf, 11, CURRENT_DATE
  FROM pessoa p
 WHERE p.tipo = 'profissional'
   AND p.cpf NOT IN (
           SELECT i.cpf FROM inscricao i WHERE i.id_tarefa = 11
       );

SELECT i.cpf, p.nome, p.tipo, i.id_tarefa, i.data_inscricao
  FROM inscricao i
  JOIN pessoa p ON p.cpf = i.cpf
 WHERE i.id_tarefa = 11
 ORDER BY p.nome;

-- ---------------------------------------------------------------------
-- 5d) Remoção que envolva integridade referencial usando CASCADE
--     Remover "Workshops" remove também as subtarefas 9 e 10 e as
--     inscrições nelas.
-- ---------------------------------------------------------------------
BEGIN;
-- Antes da remoção
SELECT id_tarefa, descricao, id_tarefa_pai FROM tarefa WHERE id_tarefa IN (8, 9, 10);
SELECT COUNT(*) AS inscricoes_workshops_antes FROM inscricao WHERE id_tarefa IN (8, 9, 10);

DELETE FROM tarefa WHERE id_tarefa = 8;

-- Depois da remoção (retorna vazio / 0)
SELECT id_tarefa, descricao, id_tarefa_pai FROM tarefa WHERE id_tarefa IN (8, 9, 10);
SELECT COUNT(*) AS inscricoes_workshops_depois FROM inscricao WHERE id_tarefa IN (8, 9, 10);
ROLLBACK;

-- ---------------------------------------------------------------------
-- 5e) Remoção que envolva integridade referencial usando SET NULL
--     Remover a "Lhama Startup" mantém as pessoas, sem empresa.
-- ---------------------------------------------------------------------
BEGIN;
-- Antes da remoção
SELECT cpf, nome, cnpj_empresa FROM pessoa WHERE cpf IN ('10000000006', '10000000013');

DELETE FROM empresa WHERE cnpj = '88888888000108';

-- Depois da remoção (cnpj_empresa passa a ser NULL)
SELECT cpf, nome, cnpj_empresa FROM pessoa WHERE cpf IN ('10000000006', '10000000013');
ROLLBACK;

-- ---------------------------------------------------------------------
-- 5f) Atualização que envolva dados obtidos de consultas a outras tabelas
--     Marca como 'pago' os serviços de prestadoras cujo patrocínio já
--     foi liberado.
-- ---------------------------------------------------------------------
BEGIN;
-- Antes da atualização
SELECT id_servico, descricao, estado, cnpj_prestadora
  FROM servico
 WHERE cnpj_prestadora IS NOT NULL;

UPDATE servico
   SET estado = 'pago'
 WHERE cnpj_prestadora IN (
           SELECT cnpj
             FROM patrocinio
            WHERE estado = 'liberado'
       );

-- Depois da atualização
SELECT id_servico, descricao, estado, cnpj_prestadora
  FROM servico
 WHERE cnpj_prestadora IS NOT NULL;
ROLLBACK;
