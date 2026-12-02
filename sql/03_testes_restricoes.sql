-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 3b) Verificação das restrições
-- Cada comando abaixo DEVE FALHAR: eles mostram que as restrições
-- (PK, NOT NULL, CHECK, FK e gatilho) estão funcionando.
-- No psql, rode com: \set ON_ERROR_STOP off (para continuar após cada erro)
-- No DBeaver, use "Executar script" (Alt+X) e marque para ignorar erros.
-- =====================================================================
SET search_path TO sec;

-- ---------- Chave primária ----------
-- T1: CPF repetido
INSERT INTO pessoa (cpf, nome, tipo) VALUES ('10000000001', 'Ana Repetida', 'profissional');

-- T2: mesma pessoa inscrita duas vezes na mesma tarefa
INSERT INTO inscricao (cpf, id_tarefa) VALUES ('10000000007', 2);

-- ---------- NOT NULL ----------
-- T3: tarefa sem pessoa responsável
INSERT INTO tarefa (descricao, valor_inscricao) VALUES ('Tarefa sem responsável', 10);

-- ---------- Domínio (CHECK) ----------
-- T4: CPF com letras / tamanho errado
INSERT INTO pessoa (cpf, nome, tipo) VALUES ('123ABC', 'CPF inválido', 'estudante');

-- T5: tipo de pessoa fora do domínio
INSERT INTO pessoa (cpf, nome, tipo) VALUES ('10000000099', 'Tipo errado', 'visitante');

-- T6: tipo de participação de empresa fora do domínio
INSERT INTO empresa_participacao (cnpj, tipo) VALUES ('33333333000103', 'apoiadora');

-- T7: estado de serviço fora do domínio
INSERT INTO servico (descricao, custo, estado, cnpj_prestadora)
VALUES ('Serviço inválido', 100, 'cancelado', '44444444000104');

-- T8: custo de serviço negativo
INSERT INTO servico (descricao, custo, cnpj_prestadora)
VALUES ('Serviço com custo negativo', -50, '44444444000104');

-- T9: estado de patrocínio fora do domínio
UPDATE patrocinio SET estado = 'pago' WHERE cnpj = '22222222000102';

-- T10: valor de patrocínio zero
UPDATE patrocinio SET valor = 0 WHERE cnpj = '33333333000103';

-- T11: tarefa como subtarefa dela mesma
UPDATE tarefa SET id_tarefa_pai = 5 WHERE id_tarefa = 5;

-- ---------- Responsável do serviço: exatamente um ----------
-- T12: serviço sem nenhum responsável
INSERT INTO servico (descricao, custo) VALUES ('Sem responsável', 100);

-- T13: serviço com os dois responsáveis ao mesmo tempo
INSERT INTO servico (descricao, custo, cnpj_prestadora, cpf_profissional)
VALUES ('Dois responsáveis', 100, '44444444000104', '10000000001');

-- T14: responsável é empresa que NÃO é prestadora de serviços (TechSoft só patrocina)
INSERT INTO servico (descricao, custo, cnpj_prestadora)
VALUES ('Prestadora inválida', 100, '33333333000103');

-- T15: responsável é pessoa ESTUDANTE (precisa ser profissional)
INSERT INTO servico (descricao, custo, cpf_profissional)
VALUES ('Estudante responsável', 100, '10000000007');

-- ---------- Patrocínio só para patrocinadora ----------
-- T16: Buffet Sabor Mineiro não é patrocinadora
INSERT INTO patrocinio (cnpj, valor) VALUES ('44444444000104', 1000);

-- ---------- Integridade referencial ----------
-- T17: pessoa associada a empresa inexistente
INSERT INTO pessoa (cpf, nome, tipo, cnpj_empresa)
VALUES ('10000000098', 'Empresa fantasma', 'estudante', '99999999000199');

-- T18: inscrição em tarefa inexistente
INSERT INTO inscricao (cpf, id_tarefa) VALUES ('10000000007', 999);

-- T19: subtarefa de uma tarefa inexistente
INSERT INTO tarefa (descricao, cpf_responsavel, id_tarefa_pai)
VALUES ('Subtarefa órfã', '10000000001', 999);

-- T20: remover pessoa que é responsável por tarefa (RESTRICT)
DELETE FROM pessoa WHERE cpf = '10000000002';

-- T21: remover prestadora que é responsável por serviço (RESTRICT)
DELETE FROM empresa WHERE cnpj = '44444444000104';

-- ---------- Empresa com pelo menos 1 tipo de participação ----------
-- T22: empresa sem nenhum tipo de participação (erro aparece no COMMIT)
BEGIN;
INSERT INTO empresa (cnpj, nome) VALUES ('99999999000199', 'Empresa sem tipo');
COMMIT;

-- T23: remover o único tipo de participação de uma empresa
BEGIN;
DELETE FROM empresa_participacao WHERE cnpj = '33333333000103';
COMMIT;

-- =====================================================================
-- Conferência: nada acima foi gravado (contagens iguais às da carga)
-- Esperado: empresa 8 | empresa_participacao 11 | patrocinio 4 |
--           pessoa 15 | tarefa 14 | inscricao 31 | servico 10
-- =====================================================================
SELECT 'empresa' AS tabela, COUNT(*) FROM empresa
UNION ALL SELECT 'empresa_participacao', COUNT(*) FROM empresa_participacao
UNION ALL SELECT 'patrocinio', COUNT(*) FROM patrocinio
UNION ALL SELECT 'pessoa', COUNT(*) FROM pessoa
UNION ALL SELECT 'tarefa', COUNT(*) FROM tarefa
UNION ALL SELECT 'inscricao', COUNT(*) FROM inscricao
UNION ALL SELECT 'servico', COUNT(*) FROM servico;

-- Atributo derivado: custo da participação de cada pessoa inscrita
SELECT p.cpf, p.nome, p.tipo, p.data_pagamento,
       custo_participacao(p.cpf) AS custo
  FROM pessoa p
 WHERE EXISTS (SELECT 1 FROM inscricao i WHERE i.cpf = p.cpf)
 ORDER BY p.nome;
