-- =====================================================================
-- Sistema de Evento Científico (SEC)
-- Seção 3b) Carga (povoamento) do BD
-- Rodar depois de 01_schema.sql
-- =====================================================================
SET search_path TO sec;

-- Empresa e seus tipos de participação entram na mesma transação,
-- porque o gatilho adiado exige pelo menos 1 tipo no COMMIT.
BEGIN;

INSERT INTO empresa (cnpj, nome) VALUES
('11111111000101', 'Universidade Federal de Uberlândia'),
('22222222000102', 'FAPEMIG'),
('33333333000103', 'TechSoft Sistemas Ltda'),
('44444444000104', 'Buffet Sabor Mineiro'),
('55555555000105', 'AudioVisual Pro'),
('66666666000106', 'Gráfica Rápida'),
('77777777000107', 'Banco do Cerrado'),
('88888888000108', 'Lhama Startup');

INSERT INTO empresa_participacao (cnpj, tipo) VALUES
('11111111000101', 'organizadora'),
('11111111000101', 'promotora'),
('22222222000102', 'promotora'),
('22222222000102', 'patrocinadora'),
('33333333000103', 'patrocinadora'),
('44444444000104', 'prestadora de servicos'),
('55555555000105', 'prestadora de servicos'),
('55555555000105', 'patrocinadora'),
('66666666000106', 'prestadora de servicos'),
('77777777000107', 'patrocinadora'),
('88888888000108', 'promotora');

COMMIT;

INSERT INTO patrocinio (cnpj, valor, estado) VALUES
('22222222000102', 50000.00, 'liberado'),
('33333333000103', 15000.00, 'previsto'),
('55555555000105',  8000.00, 'liberado'),
('77777777000107', 20000.00, 'previsto');

INSERT INTO pessoa (cpf, nome, tipo, cnpj_empresa, data_pagamento) VALUES
('10000000001', 'Ana Souza',        'profissional', '11111111000101', DATE '2026-10-10'),
('10000000002', 'Bruno Lima',       'profissional', '11111111000101', DATE '2026-10-15'),
('10000000003', 'Carla Mendes',     'profissional', '33333333000103', DATE '2026-11-05'),
('10000000004', 'Diego Rocha',      'profissional', '55555555000105', NULL),
('10000000005', 'Elisa Martins',    'profissional', NULL,             DATE '2026-10-20'),
('10000000006', 'Fábio Teixeira',   'profissional', '88888888000108', DATE '2026-11-10'),
('10000000007', 'Gabriela Alves',   'estudante',    '11111111000101', DATE '2026-10-01'),
('10000000008', 'Henrique Costa',   'estudante',    '11111111000101', DATE '2026-11-12'),
('10000000009', 'Isabela Ferreira', 'estudante',    '11111111000101', NULL),
('10000000010', 'João Pereira',     'estudante',    '33333333000103', DATE '2026-10-25'),
('10000000011', 'Karen Oliveira',   'estudante',    NULL,             DATE '2026-11-02'),
('10000000012', 'Lucas Ribeiro',    'estudante',    NULL,             DATE '2026-10-30'),
('10000000013', 'Mariana Santos',   'estudante',    '88888888000108', NULL),
('10000000014', 'Nicolas Barbosa',  'profissional', '77777777000107', DATE '2026-10-18'),
('10000000015', 'Olívia Cardoso',   'estudante',    '11111111000101', DATE '2026-11-20');

-- Tarefas de nível mais alto primeiro, depois as subtarefas
INSERT INTO tarefa (id_tarefa, descricao, valor_inscricao, cpf_responsavel, id_tarefa_pai) VALUES
(1,  'Palestras',                               0.00, '10000000001', NULL),
(2,  'Palestra de abertura: IA na Educação',   50.00, '10000000001', 1),
(3,  'Palestra: Bancos de Dados Distribuídos', 40.00, '10000000002', 1),
(4,  'Minicursos',                              0.00, '10000000002', NULL),
(5,  'Minicurso de PostgreSQL',                80.00, '10000000002', 4),
(6,  'Minicurso de Python para Dados',         70.00, '10000000005', 4),
(7,  'Minicurso de React',                     60.00, '10000000003', 4),
(8,  'Workshops',                               0.00, '10000000005', NULL),
(9,  'Workshop de Robótica',                   90.00, '10000000006', 8),
(10, 'Workshop de Git',                        30.00, '10000000003', 8),
(11, 'Sessão de pôsteres',                     25.00, '10000000001', NULL),
(12, 'Credenciamento',                          0.00, '10000000007', NULL),
(13, 'Montagem da mesa de credenciamento',      0.00, '10000000008', 12),
(14, 'Entrega de crachás',                      0.00, '10000000009', 12);

-- Ajusta a sequência do SERIAL depois de inserir ids explícitos
SELECT setval('tarefa_id_tarefa_seq', (SELECT MAX(id_tarefa) FROM tarefa));

INSERT INTO inscricao (cpf, id_tarefa, data_inscricao) VALUES
('10000000007',  2, DATE '2026-09-20'),
('10000000007',  5, DATE '2026-09-20'),
('10000000007', 11, DATE '2026-09-21'),
('10000000008',  2, DATE '2026-09-22'),
('10000000008',  6, DATE '2026-09-22'),
('10000000008',  9, DATE '2026-09-25'),
('10000000009',  3, DATE '2026-09-23'),
('10000000009',  7, DATE '2026-09-23'),
('10000000010',  2, DATE '2026-09-24'),
('10000000010',  5, DATE '2026-09-24'),
('10000000010', 10, DATE '2026-09-24'),
('10000000011',  6, DATE '2026-09-28'),
('10000000011',  9, DATE '2026-09-28'),
('10000000011', 11, DATE '2026-09-29'),
('10000000012',  2, DATE '2026-10-01'),
('10000000012',  7, DATE '2026-10-01'),
('10000000013',  9, DATE '2026-10-03'),
('10000000013', 10, DATE '2026-10-03'),
('10000000015',  2, DATE '2026-10-05'),
('10000000015',  3, DATE '2026-10-05'),
('10000000015',  5, DATE '2026-10-05'),
('10000000015',  6, DATE '2026-10-06'),
('10000000003',  2, DATE '2026-09-15'),
('10000000004',  3, DATE '2026-09-16'),
('10000000004',  9, DATE '2026-09-16'),
('10000000005',  2, DATE '2026-09-17'),
('10000000006',  5, DATE '2026-09-18'),
('10000000006', 10, DATE '2026-09-18'),
('10000000014',  2, DATE '2026-09-19'),
('10000000014',  3, DATE '2026-09-19'),
('10000000014', 11, DATE '2026-09-19');

-- Serviços: responsável é uma prestadora OU um profissional
INSERT INTO servico (descricao, custo, estado, cnpj_prestadora, cpf_profissional) VALUES
('Coffee break (3 dias)',               12000.00, 'contratado', '44444444000104', NULL),
('Almoço dos palestrantes',              3500.00, 'previsto',   '44444444000104', NULL),
('Som e projeção do auditório',          6000.00, 'executado',  '55555555000105', NULL),
('Filmagem e transmissão online',        4500.00, 'pago',       '55555555000105', NULL),
('Impressão de crachás e certificados',  1800.00, 'pago',       '66666666000106', NULL),
('Banners e sinalização',                2200.00, 'contratado', '66666666000106', NULL),
('Desenvolvimento do site do evento',    3000.00, 'pago',       NULL, '10000000006'),
('Fotografia do evento',                 1500.00, 'previsto',   NULL, '10000000004'),
('Tradução simultânea da palestra',      2500.00, 'contratado', NULL, '10000000014'),
('Suporte técnico ao laboratório',        800.00, 'executado',  NULL, '10000000003');
