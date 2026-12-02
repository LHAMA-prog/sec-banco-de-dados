# Sistema de Evento Científico (SEC)

**Projeto de esquema de banco de dados relacional e implementação em PostgreSQL**

Trabalho final da disciplina **Banco de Dados I**, do curso de Sistemas de Informação da **Universidade Federal de Uberlândia (UFU)**, 2026.

O projeto modela o banco de dados de um evento científico: quem participa (estudantes e profissionais), quais empresas estão envolvidas (organizadoras, promotoras, patrocinadoras e prestadoras de serviço), as atividades do evento (palestras, minicursos, workshops e suas subtarefas), as inscrições e os serviços contratados. O trabalho percorre todas as etapas: modelo conceitual (EER), mapeamento para o modelo relacional, análise de dependências funcionais e 3FN, criação do esquema com restrições, carga de dados, testes de restrições, consultas, DML, visões e transações concorrentes.

---

## Sumário

1. [Integrantes](#integrantes)
2. [Estrutura do repositório](#estrutura-do-repositório)
3. [Como executar](#como-executar)
4. [Hipóteses adotadas](#1-hipóteses-adotadas)
5. [Modelo conceitual (EER)](#2a-modelo-conceitual-eer)
6. [Modelo relacional](#2b-modelo-relacional)
7. [Dependências funcionais e 3FN](#2c-dependências-funcionais-e-3fn)
8. [Criação do esquema](#3a-criação-do-esquema)
9. [Carga de dados](#3b-carga-de-dados)
10. [Testes das restrições](#3c-testes-das-restrições)
11. [Consultas](#4-consultas)
12. [DML: inserções, remoções e atualizações](#5-dml-inserções-remoções-e-atualizações)
13. [Visões](#6-visões)
14. [Transações, concorrência e deadlock](#7-transações-concorrência-e-deadlock)

---

## Integrantes

- Isac Alves
- Lara Zuleika Antunes Silva
- Karyna Silva Leite
- Laura Grazielle Castro Nascimento

---

## Estrutura do repositório

```
sec-banco-de-dados/
├── README.md
├── docs/
│   └── diagrama-eer.png          Diagrama EER (notação de Elmasri e Navathe)
└── sql/
    ├── 01_schema.sql             Seção 3a: esquema, restrições, gatilho e função
    ├── 02_carga.sql              Seção 3b: povoamento das tabelas
    ├── 03_testes_restricoes.sql  Seção 3b: 23 comandos que devem ser rejeitados
    ├── 04_consultas.sql          Seção 4: junções, agregações, HAVING e subconsultas
    ├── 05_dml.sql                Seção 5: INSERT, DELETE (CASCADE / SET NULL) e UPDATE
    ├── 06_visoes.sql             Seção 6: visões de confidencialidade, disponibilidade e integridade
    └── 07_transacoes.sql         Seção 7: autocommit, bloqueio e deadlock (duas sessões)
```

Os arquivos são numerados na ordem em que devem ser executados.

---

## Como executar

**Requisito:** PostgreSQL 11 ou mais recente. Testado no PostgreSQL 15.

Todo o projeto fica no schema `sec`. O primeiro script apaga e recria esse schema, então ele pode ser rodado várias vezes.

### Pelo psql (terminal)

```bash
createdb sec
psql -d sec -f sql/01_schema.sql
psql -d sec -f sql/02_carga.sql
psql -d sec -f sql/03_testes_restricoes.sql   # os 23 erros são esperados
psql -d sec -f sql/04_consultas.sql
psql -d sec -f sql/05_dml.sql
psql -d sec -f sql/06_visoes.sql
```

Para o `07_transacoes.sql`, abra **dois terminais** (`psql -d sec` em cada um) e siga os passos indicados nos comentários `[TERMINAL 1]` e `[TERMINAL 2]`.

### Pelo DBeaver

1. Crie uma conexão PostgreSQL (*Banco de dados → Nova conexão → PostgreSQL*) apontando para o seu servidor e banco.
2. Abra cada arquivo da pasta `sql/` em *Arquivo → Abrir arquivo...* e associe o editor à conexão (ícone de conexão na barra do editor).
3. Execute o script inteiro com **Alt+X** (*Executar script SQL*), na ordem 01 → 06.
4. No `03_testes_restricoes.sql`, quando o DBeaver perguntar o que fazer no erro, escolha **Ignorar todos**: cada comando desse arquivo foi feito para falhar.
5. Para o `07_transacoes.sql`, abra dois editores SQL com sessões separadas (*Editor SQL → Abrir editor SQL separado* ou, nas preferências da conexão, habilite "Abrir conexão separada para cada editor") e desative o auto-commit (ícone na barra de ferramentas) quando o passo pedir controle manual da transação. Execute os comandos um a um com **Ctrl+Enter**.

---

## 1) Hipóteses adotadas

Pontos que não estavam explícitos na descrição do SEC e foram definidos pelo grupo:

| # | Hipótese |
|---|----------|
| H1 | O BD guarda os dados de **um único evento científico**, por isso não existe a entidade EVENTO. |
| H2 | Toda tarefa tem um identificador numérico (`id_tarefa`) e um valor de inscrição (`valor_inscricao`, em R$). Tarefas que só agrupam outras têm valor 0. |
| H3 | O **custo da participação** de uma pessoa é um atributo **derivado** (calculado, não armazenado): soma dos valores das tarefas em que ela está inscrita × 0,5 se for estudante × 1,2 se a data de pagamento for posterior a 31/10/2026. |
| H4 | A data de pagamento é um atributo de PESSOA. Valor nulo indica que a pessoa ainda não pagou. |
| H5 | A inscrição registra a data em que a pessoa se inscreveu na tarefa (`data_inscricao`). |
| H6 | Todo serviço tem um identificador numérico (`id_servico`). |
| H7 | Ao remover uma tarefa, suas subtarefas também são removidas. Ao remover uma empresa, as pessoas associadas a ela permanecem no BD, sem empresa. |

---

## 2a) Modelo conceitual (EER)

![Diagrama EER do SEC](docs/diagrama-eer.png)

O EER tem **4 entidades principais** (PESSOA, EMPRESA, TAREFA e SERVICO), **2 especializações totais**, **1 categoria** e **5 relacionamentos**.

- **PESSOA**, com especialização **total e disjunta (d)** em ESTUDANTE ou PROFISSIONAL. Toda pessoa é exatamente um dos dois.
- **EMPRESA**, com especialização **total e sobreposta (o)** definida pelo atributo multivalorado `tipo_participacao`: PRESTADORA, ORGANIZADORA, PROMOTORA e PATROCINADORA. Uma empresa pode ter vários papéis ao mesmo tempo. Só a PATROCINADORA tem atributos próprios (`valor` e `estado`).
- **RESPONSAVEL_SERVICO** é uma **categoria (união, U)** de PROFISSIONAL e PRESTADORA. Ela representa o requisito de que cada serviço tem um único responsável, que pode ser uma empresa prestadora ou uma pessoa física profissional.
- **TAREFA** tem um **auto-relacionamento hierárquico** (SUBTAREFA_DE, 1:N): uma tarefa superior pode ter várias subtarefas.

Relacionamentos:

| Relacionamento | Entidades | Cardinalidade | Observação |
|---|---|---|---|
| ASSOCIADA_A | PESSOA – EMPRESA | N:1 | opcional para a pessoa |
| INSCREVE_SE | PESSOA – TAREFA | M:N | atributo `data_inscricao` |
| RESPONSAVEL_TAREFA | PESSOA – TAREFA | 1:N | participação total de TAREFA |
| RESPONSAVEL | RESPONSAVEL_SERVICO – SERVICO | 1:N | participação total de SERVICO |
| SUBTAREFA_DE | TAREFA – TAREFA | 1:N | auto-relacionamento |

O atributo `custo_participacao` de PESSOA é **derivado** (oval tracejado) e é calculado por uma função no BD.

---

## 2b) Modelo relacional

O EER gera **7 relações**. Notação: **negrito** = chave primária; *itálico* = chave estrangeira.

- EMPRESA(**cnpj**, nome)
- EMPRESA_PARTICIPACAO(***cnpj***, **tipo**)
- PATROCINIO(***cnpj***, *tipo*, valor, estado)
- PESSOA(**cpf**, nome, tipo, *cnpj_empresa*, data_pagamento)
- TAREFA(**id_tarefa**, descricao, valor_inscricao, *cpf_responsavel*, *id_tarefa_pai*)
- INSCRICAO(***cpf***, ***id_tarefa***, data_inscricao)
- SERVICO(**id_servico**, descricao, custo, estado, *cnpj_prestadora*, *tipo_empresa*, *cpf_profissional*, *tipo_pessoa*)

### Restrições de integridade referencial

| FK | De | Para | Ação ao remover |
|---|---|---|---|
| FK1 | EMPRESA_PARTICIPACAO.cnpj | EMPRESA | CASCADE |
| FK2 | PATROCINIO.(cnpj, tipo) | EMPRESA_PARTICIPACAO | CASCADE |
| FK3 | PESSOA.cnpj_empresa | EMPRESA | SET NULL (H7) |
| FK4 | TAREFA.cpf_responsavel | PESSOA | RESTRICT |
| FK5 | TAREFA.id_tarefa_pai | TAREFA | CASCADE (H7) |
| FK6 | INSCRICAO.cpf | PESSOA | CASCADE |
| FK7 | INSCRICAO.id_tarefa | TAREFA | CASCADE |
| FK8 | SERVICO.(cnpj_prestadora, tipo_empresa) | EMPRESA_PARTICIPACAO | RESTRICT |
| FK9 | SERVICO.(cpf_profissional, tipo_pessoa) | UNIQUE PESSOA.(cpf, tipo) | RESTRICT |

Todas as FKs usam `ON UPDATE CASCADE`.

### Restrições de domínio

- `EMPRESA_PARTICIPACAO.tipo` ∈ {organizadora, promotora, patrocinadora, prestadora de servicos}
- `PESSOA.tipo` ∈ {estudante, profissional}
- `SERVICO.estado` ∈ {previsto, contratado, executado, pago}
- `PATROCINIO.estado` ∈ {previsto, liberado}
- `PATROCINIO.tipo` = 'patrocinadora'; `SERVICO.tipo_empresa` = 'prestadora de servicos'; `SERVICO.tipo_pessoa` = 'profissional'
- `EMPRESA.cnpj` são cadeias de 14 dígitos; `PESSOA.cpf` são cadeias de 11 dígitos
- `PATROCINIO.valor > 0`; `SERVICO.custo ≥ 0`; `TAREFA.valor_inscricao ≥ 0`
- `TAREFA.id_tarefa_pai ≠ TAREFA.id_tarefa`
- Em SERVICO, **exatamente um** entre `cnpj_prestadora` e `cpf_profissional` é não nulo
- Não nulos: nomes, descrições, `PESSOA.tipo`, `TAREFA.cpf_responsavel`, valores, custos e estados

### Decisões de mapeamento

1. **Especialização de PESSOA** (total e disjunta, sem atributos próprios nas subclasses): mapeada em uma única relação com o atributo discriminador `tipo`.
2. **Especialização de EMPRESA** (total e sobreposta, definida pelo atributo multivalorado `tipo_participacao`): o atributo multivalorado vira a relação EMPRESA_PARTICIPACAO. Só a subclasse PATROCINADORA tem atributos próprios, então só ela vira relação própria, PATROCINIO. A FK2 composta, com `tipo` fixo em `'patrocinadora'`, garante que só empresa patrocinadora tem patrocínio.
3. **Categoria RESPONSAVEL_SERVICO** (união de PRESTADORA e PROFISSIONAL): as superclasses têm chaves diferentes (cnpj e cpf). Em vez de criar uma chave substituta, o relacionamento 1:N com SERVICO foi mapeado como **duas FKs opcionais** em SERVICO, com um CHECK que exige que exatamente uma esteja preenchida. As FKs compostas FK8 e FK9 garantem que a empresa é prestadora e que a pessoa é profissional.
4. **"Uma empresa deve ter um ou mais tipos de participação"** não se expressa com FK nem CHECK. Ela foi implementada com um **gatilho de restrição adiado** (`DEFERRABLE INITIALLY DEFERRED`), verificado no `COMMIT`.

---

## 2c) Dependências funcionais e 3FN

Critério usado:

1. **1FN:** todos os atributos são atômicos e monovalorados.
2. **2FN:** está na 1FN e nenhum atributo não chave depende de *parte* de uma chave composta (sem DF parcial).
3. **3FN:** está na 2FN e nenhum atributo não chave depende de outro atributo não chave (sem DF transitiva).

| Relação | Chave | DFs não triviais | DF parcial? | DF transitiva? |
|---|---|---|---|---|
| EMPRESA | cnpj | cnpj → nome | Não (chave simples) | Não |
| EMPRESA_PARTICIPACAO | {cnpj, tipo} | Nenhuma (todos os atributos são chave) | Não | Não |
| PATROCINIO | cnpj | cnpj → tipo, valor, estado | Não (chave simples) | Não |
| PESSOA | cpf | cpf → nome, tipo, cnpj_empresa, data_pagamento | Não (chave simples) | Não |
| TAREFA | id_tarefa | id_tarefa → descricao, valor_inscricao, cpf_responsavel, id_tarefa_pai | Não (chave simples) | Não |
| INSCRICAO | {cpf, id_tarefa} | {cpf, id_tarefa} → data_inscricao | Não | Não |
| SERVICO | id_servico | id_servico → descricao, custo, estado, cnpj_prestadora, tipo_empresa, cpf_profissional, tipo_pessoa | Não (chave simples) | Não |

**Por que não há DF parcial:** só pode existir em chave composta. As únicas relações com chave composta são EMPRESA_PARTICIPACAO, que não tem atributo não chave, e INSCRICAO. Em INSCRICAO, a data depende do par: `cpf` sozinho não determina a data (a mesma pessoa se inscreve em datas diferentes), nem `id_tarefa` sozinho (pessoas diferentes se inscrevem na mesma tarefa em datas diferentes).

**Por que não há DF transitiva:** exigiria um atributo não chave determinando outro. Exemplos verificados:

- PESSOA: `cnpj_empresa → nome`? Não. Várias pessoas da mesma empresa têm nomes diferentes; o nome da empresa fica em EMPRESA.
- TAREFA: `cpf_responsavel → descricao`? Não. A mesma pessoa é responsável por várias tarefas.
- SERVICO: `cnpj_prestadora → custo`? Não. A mesma prestadora tem serviços de custos diferentes.
- PATROCINIO e SERVICO: `tipo`, `tipo_empresa` e `tipo_pessoa` têm valor constante (domínio de um só valor). Eles existem só para a FK composta e não determinam nenhum outro atributo.
- `custo_participacao` depende de dados de PESSOA, INSCRICAO e TAREFA. Armazená-lo em PESSOA criaria redundância, por isso ele é derivado (H3).

### Processo de decomposição (exemplo)

Partindo de uma versão não normalizada da inscrição:

```
INSCRICAO_V0(cpf, id_tarefa, nome_pessoa, cnpj_empresa, nome_empresa,
             descricao_tarefa, valor_inscricao, data_inscricao)
```

**Passo 1, listar as DFs:**

- {cpf, id_tarefa} → data_inscricao
- cpf → nome_pessoa, cnpj_empresa
- id_tarefa → descricao_tarefa, valor_inscricao
- cnpj_empresa → nome_empresa

**Passo 2, eliminar DFs parciais (2FN):** `cpf → …` e `id_tarefa → …` dependem só de parte da chave.

- R1(cpf, nome_pessoa, cnpj_empresa, nome_empresa)
- R2(id_tarefa, descricao_tarefa, valor_inscricao)
- R3(cpf, id_tarefa, data_inscricao)

**Passo 3, eliminar DFs transitivas (3FN):** em R1, `cpf → cnpj_empresa → nome_empresa`.

- R1a(cpf, nome_pessoa, cnpj_empresa) → PESSOA
- R1b(cnpj_empresa, nome_empresa) → EMPRESA

**Resultado:** R1a, R1b, R2 e R3 são exatamente PESSOA, EMPRESA, TAREFA e INSCRICAO do esquema final. Todas estão na 3FN, e a decomposição é **sem perda**, porque cada junção é feita pela chave de uma das relações.

---

## 3a) Criação do esquema

Arquivo: [`sql/01_schema.sql`](sql/01_schema.sql)

- Cria o schema `sec` e as 7 tabelas com PKs, FKs (inclusive compostas), `CHECK`, `UNIQUE`, `NOT NULL` e valores `DEFAULT`.
- CPF e CNPJ são validados por expressão regular (`'^[0-9]{11}$'` e `'^[0-9]{14}$'`).
- `id_tarefa` e `id_servico` são `SERIAL`.
- **Gatilho adiado** `verifica_empresa_tem_participacao()`, ligado a dois *constraint triggers*:
  - `tg_empresa_tem_participacao`: depois de `INSERT` em `empresa`;
  - `tg_participacao_nao_vazia`: depois de `DELETE`/`UPDATE` em `empresa_participacao`.

  Como são `DEFERRABLE INITIALLY DEFERRED`, a verificação acontece no `COMMIT`. Isso permite inserir a empresa e seus tipos na mesma transação, e impede que uma empresa fique sem nenhum tipo.
- **Função `custo_participacao(cpf)`**: implementa o atributo derivado da hipótese H3.

```sql
SELECT nome, custo_participacao(cpf) FROM sec.pessoa;
```

---

## 3b) Carga de dados

Arquivo: [`sql/02_carga.sql`](sql/02_carga.sql)

| Tabela | Linhas | Conteúdo |
|---|---|---|
| empresa | 8 | UFU, FAPEMIG, TechSoft, Buffet Sabor Mineiro, AudioVisual Pro, Gráfica Rápida, Banco do Cerrado, Lhama Startup |
| empresa_participacao | 11 | papéis de cada empresa (algumas têm mais de um) |
| patrocinio | 4 | FAPEMIG, TechSoft, AudioVisual Pro e Banco do Cerrado |
| pessoa | 15 | 7 profissionais e 8 estudantes |
| tarefa | 14 | 5 tarefas de nível mais alto (Palestras, Minicursos, Workshops, Sessão de pôsteres, Credenciamento) e 9 subtarefas |
| inscricao | 31 | inscrições de estudantes e profissionais |
| servico | 10 | 6 de empresas prestadoras e 4 de profissionais |

Empresas e seus tipos de participação são inseridos dentro do mesmo `BEGIN … COMMIT`, por causa do gatilho adiado. Depois de inserir tarefas com `id_tarefa` explícito, a sequência do `SERIAL` é ajustada com `setval`.

Todos os CPFs, CNPJs e nomes de pessoas são **fictícios**.

---

## 3c) Testes das restrições

Arquivo: [`sql/03_testes_restricoes.sql`](sql/03_testes_restricoes.sql)

São 23 comandos que **devem ser rejeitados** pelo SGBD, um para cada tipo de restrição:

| Teste | O que tenta fazer | Restrição que bloqueia |
|---|---|---|
| T1 | CPF repetido | PK `pessoa_pkey` |
| T2 | mesma inscrição duas vezes | PK `pk_inscricao` |
| T3 | tarefa sem responsável | NOT NULL |
| T4 | CPF com letras | `ck_pessoa_cpf` |
| T5 | tipo de pessoa "visitante" | `ck_pessoa_tipo` |
| T6 | participação "apoiadora" | `ck_participacao_tipo` |
| T7 | serviço "cancelado" | `ck_servico_estado` |
| T8 | custo negativo | `ck_servico_custo` |
| T9 | patrocínio "pago" | `ck_patrocinio_estado` |
| T10 | patrocínio com valor 0 | `ck_patrocinio_valor` |
| T11 | tarefa subtarefa dela mesma | `ck_tarefa_pai` |
| T12 | serviço sem responsável | `ck_servico_um_responsavel` |
| T13 | serviço com dois responsáveis | `ck_servico_um_responsavel` |
| T14 | serviço de empresa que não é prestadora | FK `fk_servico_prestadora` |
| T15 | serviço com responsável estudante | FK `fk_servico_profissional` |
| T16 | patrocínio de empresa não patrocinadora | FK `fk_patrocinio_participacao` |
| T17 | pessoa ligada a empresa inexistente | FK `fk_pessoa_empresa` |
| T18 | inscrição em tarefa inexistente | FK `fk_inscricao_tarefa` |
| T19 | subtarefa de tarefa inexistente | FK `fk_tarefa_pai` |
| T20 | remover pessoa responsável por tarefa | FK `fk_tarefa_responsavel` (RESTRICT) |
| T21 | remover prestadora com serviço | FK `fk_servico_prestadora` (RESTRICT) |
| T22 | empresa sem tipo de participação | gatilho adiado (erro no COMMIT) |
| T23 | remover o único tipo de uma empresa | gatilho adiado (erro no COMMIT) |

No fim, o script confere que nada foi gravado (as contagens continuam 8 / 11 / 4 / 15 / 14 / 31 / 10) e mostra o custo de participação de cada pessoa inscrita, por exemplo:

| Pessoa | Tipo | Pagamento | Custo |
|---|---|---|---|
| Gabriela Alves | estudante | 01/10/2026 | R$ 77,50 |
| Henrique Costa | estudante | 12/11/2026 (atrasado, ×1,2) | R$ 126,00 |
| Diego Rocha | profissional | não pagou | R$ 130,00 |

---

## 4) Consultas

Arquivo: [`sql/04_consultas.sql`](sql/04_consultas.sql)

**4a) Junções**

1. Pessoas e o nome da empresa a que estão associadas.
2. Tarefas com o responsável e a tarefa superior (auto-junção com `LEFT JOIN`).
3. Serviços com o nome do responsável, empresa ou profissional (`COALESCE` + `CASE`).

**4b) Funções de agregação**

1. Estatísticas de custo dos serviços: média R$ 3.780,00, total R$ 37.800,00, maior R$ 12.000,00, menor R$ 800,00.
2. Total de inscrições (31) e receita bruta (R$ 1.735,00).
3. Quantidade de tarefas pagas (8) e média do valor de inscrição (R$ 55,63).

**4c) GROUP BY / HAVING**

1. Tarefas com 3 ou mais inscritos.
2. Estados de serviço com custo total acima de R$ 5.000,00.
3. Empresas com 2 ou mais pessoas associadas.

**4d) Subconsultas**

1. Inscritos no Minicurso de PostgreSQL (`IN`).
2. Serviços com custo acima da média geral (subconsulta escalar).
3. Inscritos em tarefas cujo responsável pertence a uma empresa organizadora (três níveis de aninhamento).

---

## 5) DML: inserções, remoções e atualizações

Arquivo: [`sql/05_dml.sql`](sql/05_dml.sql)

| Item | Operação | O que demonstra |
|---|---|---|
| 5a | `INSERT` em `inscricao` | integridade referencial (FK para pessoa e tarefa) |
| 5b | `INSERT` em `servico` | cláusulas `CHECK` (estado, custo, um único responsável) |
| 5c | `INSERT … SELECT` | inscreve todos os profissionais na Sessão de pôsteres a partir da tabela `pessoa` |
| 5d | `DELETE` da tarefa "Workshops" | **CASCADE**: removem-se junto as subtarefas 9 e 10 e as inscrições nelas |
| 5e | `DELETE` da empresa "Lhama Startup" | **SET NULL**: as pessoas continuam, com `cnpj_empresa` nulo |
| 5f | `UPDATE … WHERE … IN (SELECT …)` | marca como pagos os serviços de prestadoras cujo patrocínio foi liberado |

5d, 5e e 5f rodam entre `BEGIN` e `ROLLBACK`: mostram o antes e o depois e desfazem a alteração. 5a, 5b e 5c ficam gravados.

---

## 6) Visões

Arquivo: [`sql/06_visoes.sql`](sql/06_visoes.sql)

| Visão | Propriedade | Como funciona |
|---|---|---|
| `vw_participantes_publico` | **Confidencialidade** | Lista nome, categoria e empresa dos participantes, **sem** CPF nem data de pagamento. |
| `vw_resumo_tarefas` | **Disponibilidade** | Junta tarefa, responsável e total de inscritos numa consulta pronta, com receita bruta estimada por tarefa. |
| `vw_patrocinios_previstos` | **Integridade** | Mostra só patrocínios em estado `previsto` e usa `WITH CHECK OPTION`: qualquer `INSERT`/`UPDATE` feito pela visão que saia desse recorte é rejeitado. |

Exemplo do `WITH CHECK OPTION` funcionando:

```sql
UPDATE sec.vw_patrocinios_previstos SET estado = 'liberado';
-- ERRO: new row violates check option for view "vw_patrocinios_previstos"
```

---

## 7) Transações, concorrência e deadlock

Arquivo: [`sql/07_transacoes.sql`](sql/07_transacoes.sql). Precisa de **duas sessões** abertas ao mesmo tempo.

### 7a) Autocommit ON × OFF

- **Autocommit ON** (padrão): cada comando é confirmado na hora. O `UPDATE` do Terminal 1 já aparece imediatamente para o Terminal 2.
- **Autocommit OFF** (`BEGIN` explícito): o Terminal 1 altera o custo do serviço 1 e não confirma. O Terminal 2 tenta alterar a mesma linha e **fica bloqueado** esperando. Quando o Terminal 1 dá `COMMIT`, o bloqueio é liberado e o Terminal 2 termina o seu `UPDATE`. No fim, o valor original é restaurado.

### 7b) Deadlock

| Passo | Terminal 1 (T1) | Terminal 2 (T2) |
|---|---|---|
| 1 | `BEGIN;` bloqueia a empresa UFU | |
| 2 | | `BEGIN;` bloqueia o serviço 1 |
| 3 | tenta alterar o serviço 1 → **espera T2** | |
| 4 | | tenta alterar a empresa UFU → **espera T1** → ciclo |
| 5 | | PostgreSQL detecta o ciclo e aborta T2 (`ERROR: deadlock detected`) |
| 6 | T1 continua; `ROLLBACK` | `ROLLBACK` para limpar a transação abortada |

O PostgreSQL detecta o ciclo de espera depois de `deadlock_timeout` (1 s por padrão), escolhe uma das transações como vítima e a aborta, liberando os bloqueios para a outra prosseguir.

---

## Tecnologias

- PostgreSQL (SQL, PL/pgSQL)
- psql e DBeaver
