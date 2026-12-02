-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 6) Visões (Integridade, Disponibilidade e Confidencialidade)
-- =====================================================================
SET search_path TO sec;

-- =====================================================================
-- 6a) Criação das três visões
-- =====================================================================

-- 1. Visão de CONFIDENCIALIDADE:
-- Expõe a lista pública de participantes e suas empresas vinculadas,
-- ocultando dados pessoais/sensíveis como CPF e data_pagamento.
CREATE OR REPLACE VIEW vw_participantes_publico AS
SELECT
    p.nome AS participante,
    p.tipo AS categoria,
    COALESCE(e.nome, 'Sem vínculo institucional') AS empresa
  FROM pessoa p
  LEFT JOIN empresa e ON e.cnpj = p.cnpj_empresa;

-- 2. Visão de DISPONIBILIDADE:
-- Consolida dados de tarefas, responsáveis (pessoa) e total de inscritos
-- (inscricao) em uma única estrutura pronta para consulta gerencial.
CREATE OR REPLACE VIEW vw_resumo_tarefas AS
SELECT
    t.id_tarefa,
    t.descricao AS tarefa,
    t.valor_inscricao,
    resp.nome AS responsavel,
    COUNT(i.cpf) AS total_inscritos,
    (t.valor_inscricao * COUNT(i.cpf)) AS receita_bruta_estimada
  FROM tarefa t
  JOIN pessoa resp ON resp.cpf = t.cpf_responsavel
  LEFT JOIN inscricao i ON i.id_tarefa = t.id_tarefa
 GROUP BY t.id_tarefa, t.descricao, t.valor_inscricao, resp.nome
 ORDER BY t.id_tarefa;

-- 3. Visão de INTEGRIDADE:
-- Filtra apenas os patrocínios ainda previstos e utiliza WITH CHECK OPTION
-- para impedir que inserções ou alterações pela visão violem o critério
-- de integridade do recorte.
CREATE OR REPLACE VIEW vw_patrocinios_previstos AS
SELECT
    cnpj,
    tipo,
    valor,
    estado
  FROM patrocinio
 WHERE estado = 'previsto'
WITH CHECK OPTION;

-- =====================================================================
-- 6b) Consultas utilizando cada uma das visões criadas
-- =====================================================================

-- Consulta na visão de Confidencialidade
SELECT * FROM vw_participantes_publico ORDER BY participante;

-- Consulta na visão de Disponibilidade
SELECT * FROM vw_resumo_tarefas;

-- Consulta na visão de Integridade
SELECT * FROM vw_patrocinios_previstos;
