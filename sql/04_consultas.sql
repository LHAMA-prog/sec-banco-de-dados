-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 4) Consultas
-- =====================================================================
SET search_path TO sec;

-- =====================================================================
-- 4a) Consultas com junção
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4a.1) Pessoas e o nome da empresa a que estão associadas
-- ---------------------------------------------------------------------
SELECT p.nome AS pessoa,
       p.tipo,
       e.nome AS empresa
  FROM pessoa p
  JOIN empresa e ON e.cnpj = p.cnpj_empresa
 ORDER BY e.nome, p.nome;

-- ---------------------------------------------------------------------
-- 4a.2) Tarefas com o nome do responsável e a descrição da tarefa
--       superior (auto-junção em TAREFA; LEFT JOIN para manter as
--       tarefas de nível mais alto, que não têm tarefa superior)
-- ---------------------------------------------------------------------
SELECT t.id_tarefa,
       t.descricao,
       p.nome        AS responsavel,
       sup.descricao AS tarefa_superior
  FROM tarefa t
  JOIN pessoa p        ON p.cpf = t.cpf_responsavel
  LEFT JOIN tarefa sup ON sup.id_tarefa = t.id_tarefa_pai
 ORDER BY t.id_tarefa;

-- ---------------------------------------------------------------------
-- 4a.3) Serviços com o nome do responsável, que pode ser uma empresa
--       prestadora ou um profissional
-- ---------------------------------------------------------------------
SELECT s.descricao,
       s.custo,
       s.estado,
       COALESCE(e.nome, p.nome) AS responsavel,
       CASE WHEN s.cnpj_prestadora IS NOT NULL
            THEN 'empresa prestadora'
            ELSE 'profissional'
       END AS tipo_responsavel
  FROM servico s
  LEFT JOIN empresa e ON e.cnpj = s.cnpj_prestadora
  LEFT JOIN pessoa  p ON p.cpf  = s.cpf_profissional
 ORDER BY tipo_responsavel, responsavel;

-- =====================================================================
-- 4b) Consultas com funções de agregação
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4b.1) Estatísticas gerais de custo dos serviços (média, soma, maior e menor)
-- ---------------------------------------------------------------------
SELECT ROUND(AVG(custo), 2) AS custo_medio,
       SUM(custo)           AS custo_total,
       MAX(custo)           AS maior_custo,
       MIN(custo)           AS menor_custo
  FROM servico;

-- ---------------------------------------------------------------------
-- 4b.2) Total de inscrições realizadas e soma do valor bruto arrecadado
-- ---------------------------------------------------------------------
SELECT COUNT(*)               AS total_inscricoes,
       SUM(t.valor_inscricao) AS receita_bruta_inscricoes
  FROM inscricao i
  JOIN tarefa t ON t.id_tarefa = i.id_tarefa;

-- ---------------------------------------------------------------------
-- 4b.3) Média de valor de inscrição e total de tarefas pagas (valor > 0)
-- ---------------------------------------------------------------------
SELECT COUNT(*)                       AS qtd_tarefas_pagas,
       ROUND(AVG(valor_inscricao), 2) AS media_valor_inscricao
  FROM tarefa
 WHERE valor_inscricao > 0;

-- =====================================================================
-- 4c) Consultas com GROUP BY / HAVING
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4c.1) Tarefas com 3 ou mais inscritos
-- ---------------------------------------------------------------------
SELECT t.id_tarefa,
       t.descricao,
       COUNT(*) AS qtd_inscritos
  FROM inscricao i
  JOIN tarefa t ON t.id_tarefa = i.id_tarefa
 GROUP BY t.id_tarefa, t.descricao
HAVING COUNT(*) >= 3
 ORDER BY qtd_inscritos DESC, t.descricao;

-- ---------------------------------------------------------------------
-- 4c.2) Estados de serviço cujo custo total passa de R$ 5.000,00
-- ---------------------------------------------------------------------
SELECT estado,
       COUNT(*)   AS qtd_servicos,
       SUM(custo) AS custo_total
  FROM servico
 GROUP BY estado
HAVING SUM(custo) > 5000
 ORDER BY custo_total DESC;

-- ---------------------------------------------------------------------
-- 4c.3) Empresas com 2 ou mais pessoas associadas
-- ---------------------------------------------------------------------
SELECT e.nome   AS empresa,
       COUNT(*) AS qtd_pessoas
  FROM pessoa p
  JOIN empresa e ON e.cnpj = p.cnpj_empresa
 GROUP BY e.cnpj, e.nome
HAVING COUNT(*) >= 2
 ORDER BY qtd_pessoas DESC, e.nome;

-- =====================================================================
-- 4d) Consultas com subconsultas
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4d.1) Subconsulta simples: pessoas inscritas no Minicurso de PostgreSQL
-- ---------------------------------------------------------------------
SELECT p.cpf,
       p.nome,
       p.tipo
  FROM pessoa p
 WHERE p.cpf IN (
           SELECT i.cpf
             FROM inscricao i
            WHERE i.id_tarefa = 5
       )
 ORDER BY p.nome;

-- ---------------------------------------------------------------------
-- 4d.2) Subconsulta simples: serviços com custo acima da média geral
-- ---------------------------------------------------------------------
SELECT id_servico,
       descricao,
       custo,
       estado
  FROM servico
 WHERE custo > (
           SELECT AVG(custo)
             FROM servico
       )
 ORDER BY custo DESC;

-- ---------------------------------------------------------------------
-- 4d.3) Subconsulta com dois níveis de aninhamento: pessoas inscritas em
--       tarefas cujo responsável está vinculado a uma empresa organizadora
-- ---------------------------------------------------------------------
SELECT DISTINCT p.cpf,
       p.nome AS participante,
       p.tipo
  FROM pessoa p
 WHERE p.cpf IN (
           SELECT i.cpf
             FROM inscricao i
            WHERE i.id_tarefa IN (
                      SELECT t.id_tarefa
                        FROM tarefa t
                       WHERE t.cpf_responsavel IN (
                                 SELECT resp.cpf
                                   FROM pessoa resp
                                   JOIN empresa_participacao ep ON ep.cnpj = resp.cnpj_empresa
                                  WHERE ep.tipo = 'organizadora'
                             )
                  )
       )
 ORDER BY p.nome;
