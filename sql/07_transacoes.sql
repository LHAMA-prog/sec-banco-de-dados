-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 7) Transações (Concorrência, Autocommit e Deadlock)
--
-- ATENÇÃO: este arquivo NÃO é para ser executado de uma vez só.
-- Abra DUAS sessões (dois terminais psql, ou dois editores SQL no
-- DBeaver com conexões separadas) e rode cada bloco no terminal
-- indicado, na ordem dos passos.
-- =====================================================================
SET search_path TO sec;

-- =====================================================================
-- 7a) Simulação de transações concorrentes (Autocommit ON e OFF)
-- =====================================================================

-- ---------------------------------------------------------------------
-- PARTE 1: Autocommit ON (padrão no psql: \set AUTOCOMMIT on)
-- Cada instrução é confirmada imediatamente após a execução.
-- ---------------------------------------------------------------------

-- [TERMINAL 1]
UPDATE servico SET estado = 'executado' WHERE id_servico = 1;
SELECT id_servico, descricao, estado FROM servico WHERE id_servico = 1;

-- [TERMINAL 2] (executado imediatamente após o Terminal 1)
-- Já enxerga 'executado', porque o Terminal 1 confirmou automaticamente.
SELECT id_servico, descricao, estado FROM servico WHERE id_servico = 1;
UPDATE servico SET estado = 'contratado' WHERE id_servico = 1;

-- ---------------------------------------------------------------------
-- PARTE 2: Autocommit OFF (\set AUTOCOMMIT off ou uso explícito de BEGIN)
-- As alterações ficam isoladas e bloqueiam a linha até o COMMIT/ROLLBACK.
-- ---------------------------------------------------------------------

-- [TERMINAL 1] Passo 1: Inicia transação e atualiza sem confirmar
BEGIN;
UPDATE servico SET custo = 12500.00 WHERE id_servico = 1;
SELECT id_servico, descricao, custo FROM servico WHERE id_servico = 1;

-- [TERMINAL 2] Passo 2: Tenta atualizar a mesma linha (fica bloqueado/aguardando)
BEGIN;
UPDATE servico SET custo = 13000.00 WHERE id_servico = 1;

-- [TERMINAL 1] Passo 3: Confirma a transação (libera o bloqueio)
COMMIT;

-- [TERMINAL 2] Passo 4: Desbloqueia, conclui o UPDATE e confirma
SELECT id_servico, descricao, custo FROM servico WHERE id_servico = 1;
COMMIT;

-- Restaura o valor original para manter a base íntegra
UPDATE servico SET custo = 12000.00 WHERE id_servico = 1;

-- =====================================================================
-- 7b) Simulação de transações concorrentes provocando um Deadlock
-- =====================================================================

-- [TERMINAL 1] Passo 1: Inicia transação e bloqueia a empresa '11111111000101'
BEGIN;
UPDATE empresa SET nome = 'UFU - Teste T1' WHERE cnpj = '11111111000101';

-- [TERMINAL 2] Passo 2: Inicia transação e bloqueia o serviço id_servico = 1
BEGIN;
UPDATE servico SET estado = 'pago' WHERE id_servico = 1;

-- [TERMINAL 1] Passo 3: Tenta atualizar o serviço id_servico = 1 (aguarda T2)
UPDATE servico SET estado = 'previsto' WHERE id_servico = 1;

-- [TERMINAL 2] Passo 4: Tenta atualizar a empresa '11111111000101' (provoca DEADLOCK!)
UPDATE empresa SET nome = 'UFU - Teste T2' WHERE cnpj = '11111111000101';

-- [TERMINAL 1] Passo 5: Após o PostgreSQL abortar T2, T1 prossegue e desfaz o teste
ROLLBACK;

-- [TERMINAL 2] Passo 6: Limpa o estado da transação abortada
ROLLBACK;
