-- =============================================================================
-- DML: carga inicial de DADOS DE TESTE (fictícios) — PostgreSQL 18
--
-- Pré-requisitos (nesta ordem):
--   1. npx prisma migrate deploy   (DDL: cria tabelas, enums, índices, CHECKs e triggers)
--   2. npx prisma db seed          (domínios + usuário ADMIN)
--   3. npm run db:seed:teste       (este arquivo, via `prisma db execute`)
--
-- Idempotente: pode rodar mais de uma vez. Ids fixos + ON CONFLICT DO NOTHING
-- (as sessões usam a unique [horarioRecorrenteId, data]). As datas são relativas a
-- CURRENT_DATE: sempre há aulas passadas (com chamada feita) e futuras (agendadas).
--
-- Todos os nomes, CPFs, telefones e e-mails são inventados.
-- Usuários de teste: senha "Teste@123" (hash bcrypt custo 12, igual ao login da API).
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- Usuários (coordenação e professores)
-- -----------------------------------------------------------------------------
INSERT INTO "usuarios" ("id", "nome", "email", "telefone", "senhaHash", "role", "ativo", "updatedAt") VALUES
  ('10000000-0000-4000-8000-000000000001', 'Coordenadora Teste',  'coordenacao@teste.csds.local', '47999990001', '$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS', 'COORDENADOR', true,  now()),
  ('10000000-0000-4000-8000-000000000002', 'Professor de Judô',   'judo@teste.csds.local',        '47999990002', '$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS', 'PROFESSOR',   true,  now()),
  ('10000000-0000-4000-8000-000000000003', 'Professora de Reforço','reforco@teste.csds.local',    '47999990003', '$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS', 'PROFESSOR',   true,  now()),
  ('10000000-0000-4000-8000-000000000004', 'Professor de Música', 'musica@teste.csds.local',      '47999990004', '$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS', 'PROFESSOR',   true,  now()),
  ('10000000-0000-4000-8000-000000000005', 'Professora Desligada','desligada@teste.csds.local',   NULL,          '$2b$12$DjLVmiopQnh9BDExDNp5le5RO1OZQxA8R7XNeVFZ7mAb4O6AZ5NeS', 'PROFESSOR',   false, now())
ON CONFLICT DO NOTHING;

UPDATE "usuarios" SET "criadoPorId" = '10000000-0000-4000-8000-000000000001'
WHERE "id" IN ('10000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000003',
               '10000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000005')
  AND "criadoPorId" IS NULL;

-- -----------------------------------------------------------------------------
-- Turmas e oficinas
-- -----------------------------------------------------------------------------
INSERT INTO "turmas" ("id", "nome", "ativa", "updatedAt") VALUES
  ('20000000-0000-4000-8000-000000000001', 'Manhã', true, now()),
  ('20000000-0000-4000-8000-000000000002', 'Tarde', true, now())
ON CONFLICT DO NOTHING;

INSERT INTO "oficinas" ("id", "nome", "slug", "descricao", "local", "ativa", "updatedAt") VALUES
  ('30000000-0000-4000-8000-000000000001', 'Judô',               'judo',               'Iniciação ao judô e disciplina.',            'Tatame',   true,  now()),
  ('30000000-0000-4000-8000-000000000002', 'Reforço Pedagógico', 'reforco-pedagogico', 'Apoio em leitura, escrita e matemática.',    'Sala 1',   true,  now()),
  ('30000000-0000-4000-8000-000000000003', 'Música',             'musica',             'Flauta, percussão e canto coral.',           'Sala 2',   true,  now()),
  ('30000000-0000-4000-8000-000000000004', 'Teatro',             'teatro',             'Oficina encerrada (mantida no histórico).', 'Auditório', false, now())
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Crianças (ficha cadastral) — 8 alunos: 4 de manhã, 3 à tarde, 1 sem turma
-- -----------------------------------------------------------------------------
INSERT INTO "criancas" (
  "id", "nome", "dataNascimento", "ativo", "dataIngresso", "dataDesligamento",
  "consentimentoLgpd", "consentimentoLgpdData", "cpf", "sexo", "corRaca", "nacionalidade",
  "municipioNascimento", "ufNascimento", "recebeBolsaFamilia", "possuiDeficiencia", "descricaoDeficiencia",
  "nomeMae", "escolaridadeMaeId", "profissaoMae", "nomePai", "escolaridadePaiId", "profissaoPai",
  "totalPessoasCasa", "tipoMoradiaId", "rua", "bairro", "cidade", "uf", "cep", "telefoneCelular",
  "escolaOrigem", "cidadeEscola", "serie", "precisaTransporteEscolar", "pessoasAutorizadasBuscar",
  "asma", "usoMedicamentosControlados", "tratamentoMedico",
  "turmaId", "criadoPorId", "updatedAt"
) VALUES
  ('50000000-0000-4000-8000-000000000001', 'Ana Clara Souza', CURRENT_DATE - INTERVAL '8 years 3 months', true, CURRENT_DATE - INTERVAL '1 year', NULL,
   true, now() - INTERVAL '1 year', '00000000101', 'F', 'Parda', 'Brasileira', 'Itajaí', 'SC', true, false, NULL,
   'Maria Souza', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Fundamental incompleto'), 'Diarista',
   'José Souza', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Fundamental completo'), 'Pedreiro',
   5, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Alugada'), 'Rua das Flores, 10', 'São Vicente', 'Itajaí', 'SC', '88309000', '47988880001',
   'EEB Professora Teste', 'Itajaí', '3º ano', false, 'Mãe e avó', false, false, NULL,
   '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000002', 'Bruno Henrique Lima', CURRENT_DATE - INTERVAL '9 years 1 month', true, CURRENT_DATE - INTERVAL '2 years', NULL,
   true, now() - INTERVAL '2 years', '00000000102', 'M', 'Preta', 'Brasileira', 'Itajaí', 'SC', true, false, NULL,
   'Joana Lima', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Não estudou'), 'Do lar',
   NULL, NULL, NULL,
   6, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Improvisada ou precária'), 'Servidão Um, s/n', 'Cordeiros', 'Itajaí', 'SC', '88311000', '47988880002',
   'EEB Professora Teste', 'Itajaí', '4º ano', true, 'Mãe', true, false, 'Bombinha para asma em crises.',
   '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000003', 'Carlos Eduardo Pereira', CURRENT_DATE - INTERVAL '10 years 6 months', true, CURRENT_DATE - INTERVAL '8 months', NULL,
   true, now() - INTERVAL '8 months', '00000000103', 'M', 'Branca', 'Brasileira', 'Navegantes', 'SC', false, false, NULL,
   'Patrícia Pereira', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Ensino médio'), 'Atendente',
   'Roberto Pereira', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Ensino médio'), 'Motorista',
   4, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Financiada'), 'Rua Brusque, 200', 'São Vicente', 'Itajaí', 'SC', '88309100', '47988880003',
   'EM Escola Teste', 'Itajaí', '5º ano', false, 'Pai e mãe', false, false, NULL,
   '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000004', 'Daniela Oliveira', CURRENT_DATE - INTERVAL '7 years 9 months', true, CURRENT_DATE - INTERVAL '3 months', NULL,
   true, now() - INTERVAL '3 months', '00000000104', 'F', 'Parda', 'Venezuelana', NULL, NULL, false, true, 'TDAH com acompanhamento no CAPSi.',
   'Yelitza Oliveira', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Ensino superior'), 'Costureira',
   NULL, NULL, NULL,
   3, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Cedida'), 'Rua Uruguai, 55', 'Cidade Nova', 'Itajaí', 'SC', '88308000', '47988880004',
   'EEB Professora Teste', 'Itajaí', '2º ano', true, 'Mãe', false, true, 'Uso de metilfenidato.',
   '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000005', 'Eduarda Santos', CURRENT_DATE - INTERVAL '11 years 2 months', true, CURRENT_DATE - INTERVAL '3 years', NULL,
   true, now() - INTERVAL '3 years', '00000000105', 'F', 'Preta', 'Brasileira', 'Itajaí', 'SC', true, false, NULL,
   'Luciana Santos', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Fundamental incompleto'), 'Auxiliar de limpeza',
   'Marcos Santos', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Não estudou'), 'Catador',
   7, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Improvisada ou precária'), 'Beco Dois, 3', 'Cordeiros', 'Itajaí', 'SC', '88311100', '47988880005',
   'EM Escola Teste', 'Itajaí', '6º ano', false, 'Mãe, pai e tia', false, false, NULL,
   '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000006', 'Felipe Andrade', CURRENT_DATE - INTERVAL '9 years 8 months', true, CURRENT_DATE - INTERVAL '1 year 6 months', NULL,
   true, now() - INTERVAL '1 year 6 months', '00000000106', 'M', 'Parda', 'Brasileira', 'Itajaí', 'SC', false, false, NULL,
   'Cristiane Andrade', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Fundamental completo'), 'Operadora de caixa',
   NULL, NULL, NULL,
   4, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Própria'), 'Rua Itália, 80', 'São Vicente', 'Itajaí', 'SC', '88309200', '47988880006',
   'EEB Professora Teste', 'Itajaí', '4º ano', false, 'Mãe e avô', false, false, NULL,
   '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', now()),
  ('50000000-0000-4000-8000-000000000007', 'Gabriela Costa', CURRENT_DATE - INTERVAL '8 years', true, CURRENT_DATE - INTERVAL '6 months', NULL,
   true, now() - INTERVAL '6 months', '00000000107', 'F', 'Branca', 'Brasileira', 'Balneário Camboriú', 'SC', true, false, NULL,
   'Fernanda Costa', (SELECT "id" FROM "escolaridades" WHERE "nome" = 'Ensino médio'), 'Recepcionista',
   NULL, NULL, NULL,
   3, (SELECT "id" FROM "tipos_moradia" WHERE "nome" = 'Alugada'), 'Rua Chile, 12', 'Cidade Nova', 'Itajaí', 'SC', '88308100', '47988880007',
   'EM Escola Teste', 'Itajaí', '3º ano', false, 'Mãe', false, false, NULL,
   '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', now()),
  -- Cadastro recente, ainda sem turma definida pela coordenação.
  ('50000000-0000-4000-8000-000000000008', 'Heitor Ramos', CURRENT_DATE - INTERVAL '6 years 10 months', true, CURRENT_DATE - INTERVAL '5 days', NULL,
   true, now() - INTERVAL '5 days', NULL, 'M', 'Parda', 'Brasileira', 'Itajaí', 'SC', false, false, NULL,
   'Sandra Ramos', NULL, NULL, NULL, NULL, NULL,
   NULL, NULL, NULL, 'São Vicente', 'Itajaí', 'SC', NULL, '47988880008',
   NULL, NULL, '1º ano', false, NULL, false, false, NULL,
   NULL, '10000000-0000-4000-8000-000000000001', now())
ON CONFLICT DO NOTHING;

-- Campos da ficha em papel (2026): nome social dos adultos, emergência, termo de imagem
-- e medicamento controlado. UPDATE: pode rodar de novo sem duplicar nada.
UPDATE "criancas" SET
  "nomeSocialMae" = NULL, "localTrabalhoMae" = 'Residências no Centro', "localTrabalhoPai" = 'Obra no Fazenda',
  "resideCom" = 'Pai, mãe e avó', "numero" = '10', "zonaRural" = false, "telefoneFixo" = '4733330001',
  "autorizaUsoImagem" = true, "autorizaDeslocamento" = true,
  "emergenciaNome" = 'Rita Souza', "emergenciaParentesco" = 'Avó', "emergenciaTelefones" = '(47) 98888-0101'
WHERE "id" = '50000000-0000-4000-8000-000000000001';

UPDATE "criancas" SET
  "resideCom" = 'Mãe e irmãos', "autorizaUsoImagem" = false, "autorizaDeslocamento" = true,
  "emergenciaNome" = 'Vizinha Cláudia', "emergenciaParentesco" = 'Vizinha', "emergenciaTelefones" = '(47) 98888-0202',
  "providenciasTratamento" = 'Em crise de asma, usar a bombinha e avisar a mãe.'
WHERE "id" = '50000000-0000-4000-8000-000000000002';

UPDATE "criancas" SET
  "nomeSocialResponsavel" = 'Lia Oliveira', "responsavelNome" = 'Luis Oliveira', "parentescoResponsavel" = 'Tio',
  "autorizaUsoImagem" = true, "autorizaDeslocamento" = false,
  "medicamentoControlado" = 'Metilfenidato', "medicamentoDosagem" = '10 mg', "medicamentoHorario" = '7h, antes da escola'
WHERE "id" = '50000000-0000-4000-8000-000000000004';

-- Restrições alimentares (domínio criado pelo seed-dominios.ts)
INSERT INTO "criancas_restricoes_alimentares" ("criancaId", "restricaoId")
SELECT v.crianca, r."id"
FROM (VALUES
  ('50000000-0000-4000-8000-000000000002', 'Intolerância à lactose'),
  ('50000000-0000-4000-8000-000000000007', 'Alergia ao glúten')
) AS v(crianca, restricao)
JOIN "restricoes_alimentares" r ON r."nome" = v.restricao
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Responsáveis e vínculos
-- -----------------------------------------------------------------------------
INSERT INTO "responsaveis" ("id", "nome", "celular", "email", "endereco", "updatedAt") VALUES
  ('40000000-0000-4000-8000-000000000001', 'Maria Souza',       '47988880001', 'maria.souza@teste.csds.local', 'Rua das Flores, 10',  now()),
  ('40000000-0000-4000-8000-000000000002', 'Tereza Souza',      '47988881001', NULL,                           'Rua das Flores, 12',  now()),
  ('40000000-0000-4000-8000-000000000003', 'Joana Lima',        '47988880002', NULL,                           'Servidão Um, s/n',    now()),
  ('40000000-0000-4000-8000-000000000004', 'Patrícia Pereira',  '47988880003', 'patricia@teste.csds.local',    'Rua Brusque, 200',    now()),
  ('40000000-0000-4000-8000-000000000005', 'Yelitza Oliveira',  '47988880004', NULL,                           'Rua Uruguai, 55',     now()),
  ('40000000-0000-4000-8000-000000000006', 'Luciana Santos',    '47988880005', NULL,                           'Beco Dois, 3',        now()),
  ('40000000-0000-4000-8000-000000000007', 'Cristiane Andrade', '47988880006', 'cris@teste.csds.local',        'Rua Itália, 80',      now()),
  ('40000000-0000-4000-8000-000000000008', 'Fernanda Costa',    '47988880007', NULL,                           'Rua Chile, 12',       now()),
  ('40000000-0000-4000-8000-000000000009', 'Sandra Ramos',      '47988880008', NULL,                           NULL,                  now())
ON CONFLICT DO NOTHING;

INSERT INTO "criancas_responsaveis" ("id", "criancaId", "responsavelId", "parentesco", "principal", "contatoEmergencia", "autorizadoBuscar") VALUES
  ('41000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000001', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000001', '40000000-0000-4000-8000-000000000002', 'AVOZINHA', false, true,  true),
  ('41000000-0000-4000-8000-000000000003', '50000000-0000-4000-8000-000000000002', '40000000-0000-4000-8000-000000000003', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000004', '50000000-0000-4000-8000-000000000003', '40000000-0000-4000-8000-000000000004', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000005', '50000000-0000-4000-8000-000000000004', '40000000-0000-4000-8000-000000000005', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000006', '50000000-0000-4000-8000-000000000005', '40000000-0000-4000-8000-000000000006', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000007', '50000000-0000-4000-8000-000000000006', '40000000-0000-4000-8000-000000000007', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000008', '50000000-0000-4000-8000-000000000007', '40000000-0000-4000-8000-000000000008', 'MAE',      true,  true,  true),
  ('41000000-0000-4000-8000-000000000009', '50000000-0000-4000-8000-000000000008', '40000000-0000-4000-8000-000000000009', 'MAE',      true,  true,  true)
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Matrículas nas oficinas (uma PAUSADA e uma ENCERRADA para testar filtros)
-- -----------------------------------------------------------------------------
INSERT INTO "matriculas_oficinas" ("id", "criancaId", "oficinaId", "status", "inicioEm", "encerradaEm", "alteradoPorId", "updatedAt") VALUES
  -- Manhã: Judô e Reforço
  ('51000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'ATIVA',     CURRENT_DATE - 300, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'ATIVA',     CURRENT_DATE - 300, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000003', '50000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000001', 'ATIVA',     CURRENT_DATE - 600, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000004', '50000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'ATIVA',     CURRENT_DATE - 600, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000005', '50000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000001', 'ATIVA',     CURRENT_DATE - 240, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000006', '50000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000002', 'PAUSADA',   CURRENT_DATE - 240, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000007', '50000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000002', 'ATIVA',     CURRENT_DATE - 90,  NULL, '10000000-0000-4000-8000-000000000001', now()),
  -- Tarde: Música e Reforço
  ('51000000-0000-4000-8000-000000000008', '50000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000003', 'ATIVA',     CURRENT_DATE - 900, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000009', '50000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000004', 'ENCERRADA', CURRENT_DATE - 900, CURRENT_DATE - 400, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000010', '50000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000002', 'ATIVA',     CURRENT_DATE - 900, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000011', '50000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000003', 'ATIVA',     CURRENT_DATE - 500, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000012', '50000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000002', 'ATIVA',     CURRENT_DATE - 500, NULL, '10000000-0000-4000-8000-000000000001', now()),
  ('51000000-0000-4000-8000-000000000013', '50000000-0000-4000-8000-000000000007', '30000000-0000-4000-8000-000000000003', 'ATIVA',     CURRENT_DATE - 180, NULL, '10000000-0000-4000-8000-000000000001', now())
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Calendário: modelo semanal, professores padrão e dias não letivos
-- diaSemana: 0 = domingo ... 6 = sábado
-- -----------------------------------------------------------------------------
INSERT INTO "horarios_recorrentes" ("id", "oficinaId", "turmaId", "diaSemana", "horaInicio", "horaFim", "vigenteDe", "ativo", "updatedAt") VALUES
  ('60000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 2, '08:00', '09:00', CURRENT_DATE - 60, true, now()), -- Judô, terça, Manhã
  ('60000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', 3, '09:15', '10:30', CURRENT_DATE - 60, true, now()), -- Reforço, quarta, Manhã
  ('60000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002', 4, '14:00', '15:00', CURRENT_DATE - 60, true, now()), -- Música, quinta, Tarde
  ('60000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', 1, '15:15', '16:30', CURRENT_DATE - 60, true, now())  -- Reforço, segunda, Tarde
ON CONFLICT DO NOTHING;

INSERT INTO "horarios_professores" ("id", "horarioId", "professorId") VALUES
  ('61000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002'),
  ('61000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000003'),
  ('61000000-0000-4000-8000-000000000003', '60000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000004'),
  ('61000000-0000-4000-8000-000000000004', '60000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000003')
ON CONFLICT DO NOTHING;

-- Um feriado (todas as turmas) e um recesso só da Tarde, ambos no período gerado.
INSERT INTO "dias_nao_letivos" ("id", "data", "descricao", "turmaId") VALUES
  ('62000000-0000-4000-8000-000000000001', CURRENT_DATE - 13, 'Feriado municipal (teste)', NULL),
  ('62000000-0000-4000-8000-000000000002', CURRENT_DATE + 10, 'Recesso da turma da tarde (teste)', '20000000-0000-4000-8000-000000000002')
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Sessões: geradas a partir do modelo semanal, de 4 semanas atrás até 2 semanas à
-- frente, pulando os dias não letivos. Passadas = REALIZADA, futuras = AGENDADA.
-- -----------------------------------------------------------------------------
INSERT INTO "sessoes_oficina" ("id", "data", "horaInicio", "horaFim", "status", "oficinaId", "turmaId", "horarioRecorrenteId", "criadaPorId", "updatedAt")
SELECT gen_random_uuid(), d::date, h."horaInicio", h."horaFim",
       (CASE WHEN d::date < CURRENT_DATE THEN 'REALIZADA' ELSE 'AGENDADA' END)::"StatusSessao",
       h."oficinaId", h."turmaId", h."id", '10000000-0000-4000-8000-000000000001', now()
FROM "horarios_recorrentes" h
CROSS JOIN generate_series(CURRENT_DATE - 28, CURRENT_DATE + 14, INTERVAL '1 day') AS d
WHERE h."id"::text LIKE '60000000-%'
  AND EXTRACT(DOW FROM d) = h."diaSemana"
  AND NOT EXISTS (
    SELECT 1 FROM "dias_nao_letivos" n
    WHERE n."data" = d::date AND (n."turmaId" IS NULL OR n."turmaId" = h."turmaId")
  )
  -- Data que já foi remarcada para outro dia: a sessão existe, só mudou de data.
  AND NOT EXISTS (
    SELECT 1 FROM "sessoes_oficina" r
    WHERE r."horarioRecorrenteId" = h."id" AND r."dataOriginal" = d::date
  )
ON CONFLICT ("horarioRecorrenteId", "data") DO NOTHING;

-- Sessão avulsa (fora do modelo semanal): ensaio de Música no próximo sábado.
INSERT INTO "sessoes_oficina" ("id", "data", "horaInicio", "horaFim", "status", "observacao", "oficinaId", "turmaId", "criadaPorId", "updatedAt")
VALUES ('63000000-0000-4000-8000-000000000001',
        CURRENT_DATE + (7 - (EXTRACT(DOW FROM CURRENT_DATE)::int + 1) % 7),
        '09:00', '11:00', 'AGENDADA', 'Ensaio da apresentação de fim de ano: trazer os instrumentos.',
        '30000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002',
        '10000000-0000-4000-8000-000000000001', now())
ON CONFLICT DO NOTHING;

-- Cancelamento: a aula de Música mais antiga do período (antes de haver chamada).
UPDATE "sessoes_oficina" SET
  "status" = 'CANCELADA',
  "justificativaAlteracao" = 'Professor em formação externa (teste).',
  "alteradaPorId" = '10000000-0000-4000-8000-000000000001',
  "alteradaEm" = now(), "updatedAt" = now()
WHERE "id" = (
  SELECT s."id" FROM "sessoes_oficina" s
  WHERE s."horarioRecorrenteId" = '60000000-0000-4000-8000-000000000003' AND s."data" < CURRENT_DATE
  ORDER BY s."data" LIMIT 1
)
AND NOT EXISTS (SELECT 1 FROM "sessoes_oficina" WHERE "horarioRecorrenteId" = '60000000-0000-4000-8000-000000000003' AND "status" = 'CANCELADA');

-- Remarcação: a próxima aula de Judô passa para o dia seguinte (guarda data/hora originais).
UPDATE "sessoes_oficina" SET
  "dataOriginal" = "data", "horaInicioOriginal" = "horaInicio", "horaFimOriginal" = "horaFim",
  "data" = "data" + 1, "horaInicio" = '10:00', "horaFim" = '11:00',
  "justificativaAlteracao" = 'Tatame em manutenção (teste).',
  "alteradaPorId" = '10000000-0000-4000-8000-000000000001',
  "alteradaEm" = now(), "updatedAt" = now()
WHERE "id" = (
  SELECT s."id" FROM "sessoes_oficina" s
  WHERE s."horarioRecorrenteId" = '60000000-0000-4000-8000-000000000001' AND s."data" >= CURRENT_DATE AND s."status" = 'AGENDADA'
  ORDER BY s."data" LIMIT 1
)
AND NOT EXISTS (SELECT 1 FROM "sessoes_oficina" WHERE "horarioRecorrenteId" = '60000000-0000-4000-8000-000000000001' AND "dataOriginal" IS NOT NULL);

-- Professores de cada sessão: copiados do modelo semanal; a avulsa fica com o de Música.
INSERT INTO "sessoes_professores" ("id", "sessaoId", "professorId")
SELECT gen_random_uuid(), s."id", hp."professorId"
FROM "sessoes_oficina" s
JOIN "horarios_professores" hp ON hp."horarioId" = s."horarioRecorrenteId"
ON CONFLICT ("sessaoId", "professorId") DO NOTHING;

INSERT INTO "sessoes_professores" ("id", "sessaoId", "professorId")
VALUES (gen_random_uuid(), '63000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000004')
ON CONFLICT ("sessaoId", "professorId") DO NOTHING;

-- -----------------------------------------------------------------------------
-- Presenças (lista de chamada): matrícula ATIVA na oficina + criança da turma da sessão.
-- Sessões REALIZADAS: chamada feita (~1 falta a cada 6, distribuição determinística),
-- com estrelas de comportamento 3–5 para quem veio. Sessões futuras: PENDENTE.
-- -----------------------------------------------------------------------------
INSERT INTO "presencas" ("id", "sessaoId", "criancaId", "status", "comportamento", "registradaPorId", "registradaEm")
SELECT gen_random_uuid(), s."id", c."id", x.status::"StatusPresenca",
       CASE WHEN x.status = 'PRESENTE' THEN 3 + abs(hashtext(s."data"::text || c."id")) % 3 END,
       CASE WHEN x.status <> 'PENDENTE' THEN sp."professorId" END,
       CASE WHEN x.status <> 'PENDENTE' THEN (s."data" + s."horaFim"::time)::timestamp END
FROM "sessoes_oficina" s
JOIN "matriculas_oficinas" m ON m."oficinaId" = s."oficinaId" AND m."status" = 'ATIVA'
JOIN "criancas" c ON c."id" = m."criancaId" AND c."turmaId" = s."turmaId" AND c."ativo"
LEFT JOIN LATERAL (
  SELECT "professorId" FROM "sessoes_professores" WHERE "sessaoId" = s."id" ORDER BY "professorId" LIMIT 1
) sp ON true
CROSS JOIN LATERAL (
  SELECT CASE
    WHEN s."status" = 'AGENDADA' THEN 'PENDENTE'
    WHEN abs(hashtext(c."id" || s."data"::text)) % 6 = 0 THEN 'FALTOU'
    ELSE 'PRESENTE'
  END AS status
) x
WHERE s."status" IN ('REALIZADA', 'AGENDADA')
ON CONFLICT ("criancaId", "sessaoId") DO NOTHING;

-- Justificativas para as faltas: uma de cada status (PENDENTE, APROVADA, REJEITADA), em ciclo.
INSERT INTO "justificativas" ("id", "presencaId", "motivo", "status", "registradaPorId", "avaliadaPorId", "avaliadaEm", "updatedAt")
SELECT gen_random_uuid(), f."id",
       (ARRAY['Consulta médica (atestado entregue).', 'Viagem com a família.', 'Sem transporte no dia.'])[f.n % 3 + 1],
       (ARRAY['APROVADA', 'PENDENTE', 'REJEITADA'])[f.n % 3 + 1]::"StatusJustificativa",
       '10000000-0000-4000-8000-000000000001',
       CASE WHEN f.n % 3 <> 1 THEN '10000000-0000-4000-8000-000000000001' END,
       CASE WHEN f.n % 3 <> 1 THEN now() END,
       now()
FROM (
  SELECT p."id", row_number() OVER (ORDER BY s."data", p."criancaId") - 1 AS n
  FROM "presencas" p JOIN "sessoes_oficina" s ON s."id" = p."sessaoId"
  WHERE p."status" = 'FALTOU'
) f
ON CONFLICT ("presencaId") DO NOTHING;

-- -----------------------------------------------------------------------------
-- Acompanhamento pedagógico
-- -----------------------------------------------------------------------------
-- Registros de aula com nota para as presenças no Reforço Pedagógico.
INSERT INTO "registros_aula" ("id", "data", "nota", "observacao", "criancaId", "oficinaId", "sessaoId", "professorId", "updatedAt")
SELECT gen_random_uuid(), s."data",
       (6 + abs(hashtext(p."id"::text)) % 9 * 0.5)::numeric(3,1),
       'Atividade de leitura e interpretação concluída.',
       p."criancaId", s."oficinaId", s."id", p."registradaPorId", now()
FROM "presencas" p
JOIN "sessoes_oficina" s ON s."id" = p."sessaoId"
WHERE p."status" = 'PRESENTE' AND s."oficinaId" = '30000000-0000-4000-8000-000000000002'
  AND NOT EXISTS (SELECT 1 FROM "registros_aula" r WHERE r."sessaoId" = s."id" AND r."criancaId" = p."criancaId");

-- Relatos de comportamento: um em cada etapa do andamento (NOVO, LIDO, CONTATO_REALIZADO).
-- Imutáveis depois de gravados (trigger): por isso entram já com o andamento final.
INSERT INTO "relatorios_comportamento" ("id", "texto", "status", "observacaoCoordenacao", "criancaId", "sessaoId", "professorId", "lidoPorId", "lidoEm", "contatoPorId", "contatoEm", "createdAt")
SELECT v.id, v.texto, v.status::"StatusRelatorioComportamento", v.obs, v.crianca, s."id", v.professor,
       CASE WHEN v.status <> 'NOVO' THEN '10000000-0000-4000-8000-000000000001' END,
       CASE WHEN v.status <> 'NOVO' THEN now() - INTERVAL '1 day' END,
       CASE WHEN v.status = 'CONTATO_REALIZADO' THEN '10000000-0000-4000-8000-000000000001' END,
       CASE WHEN v.status = 'CONTATO_REALIZADO' THEN now() END,
       (s."data" + s."horaFim"::time)::timestamp
FROM (VALUES
  ('70000000-0000-4000-8000-000000000001', 'Empurrou um colega durante o aquecimento e se recusou a pedir desculpas.', 'NOVO', NULL,
   '50000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002'),
  ('70000000-0000-4000-8000-000000000002', 'Chegou muito quieta e chorou no início da aula; disse que não dormiu bem.', 'LIDO', 'Acompanhar nas próximas aulas.',
   '50000000-0000-4000-8000-000000000004', '60000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000003'),
  ('70000000-0000-4000-8000-000000000003', 'Usou palavrões repetidas vezes e saiu da sala sem autorização.', 'CONTATO_REALIZADO', 'Mãe contatada por telefone; vai conversar em casa.',
   '50000000-0000-4000-8000-000000000005', '60000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000004')
) AS v(id, texto, status, obs, crianca, horario, professor)
JOIN LATERAL (
  SELECT so."id", so."data", so."horaFim" FROM "sessoes_oficina" so
  WHERE so."horarioRecorrenteId" = v.horario::text AND so."status" = 'REALIZADA'
  ORDER BY so."data" DESC LIMIT 1
) s ON true
ON CONFLICT DO NOTHING;

-- Linha do tempo do aluno (só inserção).
INSERT INTO "historico_aluno" ("id", "tipo", "descricao", "dataEvento", "automatico", "criancaId", "registradoPorId")
SELECT ('52000000-0000-4000-8000-0000000000' || lpad(row_number() OVER (ORDER BY c."id")::text, 2, '0'))::text,
       'INGRESSO', 'Ingresso na Casa São Domingos.', c."dataIngresso", true, c."id", '10000000-0000-4000-8000-000000000001'
FROM "criancas" c WHERE c."id"::text LIKE '50000000-%'
ON CONFLICT DO NOTHING;

INSERT INTO "historico_aluno" ("id", "tipo", "descricao", "dataEvento", "automatico", "criancaId", "registradoPorId") VALUES
  ('52000000-0000-4000-8000-000000000101', 'TRANSFERENCIA_TURMA', 'Transferido da Tarde para a Manhã.', CURRENT_DATE - 200, true,
   '50000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001'),
  ('52000000-0000-4000-8000-000000000102', 'OBSERVACAO', 'Família participou da reunião de pais.', CURRENT_DATE - 20, false,
   '50000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001')
ON CONFLICT DO NOTHING;

INSERT INTO "transferencias_turma" ("id", "criancaId", "deTurmaId", "paraTurmaId", "motivo", "alteradoPorId", "createdAt") VALUES
  ('53000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000003',
   '20000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001',
   'Mudou o turno da escola regular.', '10000000-0000-4000-8000-000000000001', now() - INTERVAL '200 days')
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Saúde / nutrição
-- -----------------------------------------------------------------------------
INSERT INTO "registros_nutricionais" ("id", "criancaId", "data", "pesoKg", "alturaM", "registradoPorId") VALUES
  ('54000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', CURRENT_DATE - 180, 24.50, 1.25, '10000000-0000-4000-8000-000000000001'),
  ('54000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000001', CURRENT_DATE - 10,  25.80, 1.28, '10000000-0000-4000-8000-000000000001'),
  ('54000000-0000-4000-8000-000000000003', '50000000-0000-4000-8000-000000000002', CURRENT_DATE - 180, 23.10, 1.31, '10000000-0000-4000-8000-000000000001'),
  ('54000000-0000-4000-8000-000000000004', '50000000-0000-4000-8000-000000000002', CURRENT_DATE - 10,  22.40, 1.33, '10000000-0000-4000-8000-000000000001'),
  ('54000000-0000-4000-8000-000000000005', '50000000-0000-4000-8000-000000000005', CURRENT_DATE - 10,  48.00, 1.45, '10000000-0000-4000-8000-000000000001')
ON CONFLICT DO NOTHING;

INSERT INTO "alertas_nutricionais" ("id", "criancaId", "descricao", "resolvido", "resolvidoEm", "resolvidoPorId") VALUES
  ('55000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000002', 'Perda de peso entre as duas últimas medições.', false, NULL, NULL),
  ('55000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000005', 'IMC acima da faixa esperada para a idade.', true, now() - INTERVAL '2 days', '10000000-0000-4000-8000-000000000001')
ON CONFLICT DO NOTHING;

-- Planos alimentares: um encerrado e o atual (só um ativo por criança, índice parcial).
INSERT INTO "planos_alimentares" ("id", "criancaId", "orientacoes", "restricoes", "vigenteDe", "vigenteAte", "ativo", "criadoPorId", "encerradoEm", "encerradoPorId", "updatedAt") VALUES
  ('56000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', 'Lanche com fruta e leite; evitar refrigerante.', NULL, CURRENT_DATE - 180, CURRENT_DATE - 11, false, '10000000-0000-4000-8000-000000000001', now() - INTERVAL '10 days', '10000000-0000-4000-8000-000000000001', now()),
  ('56000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000001', 'Café da manhã reforçado e lanche com proteína nas aulas de Judô.', 'Sem lactose', CURRENT_DATE - 10, CURRENT_DATE + 80, true, '10000000-0000-4000-8000-000000000001', NULL, NULL, now())
ON CONFLICT DO NOTHING;

-- Metas nutricionais: uma em andamento e uma já encerrada como atingida.
INSERT INTO "metas_nutricionais" ("id", "criancaId", "tipo", "valorInicial", "valorAlvo", "prazo", "situacao", "observacao", "criadoPorId", "encerradaEm", "encerradaPorId", "updatedAt") VALUES
  ('57000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', 'PESO', 25.80, 26.50, CURRENT_DATE + 60, 'EM_ANDAMENTO', 'Ganho de peso gradual.', '10000000-0000-4000-8000-000000000001', NULL, NULL, now()),
  ('57000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000002', 'IMC', 13.50, 14.00, CURRENT_DATE - 5, 'ATINGIDA', NULL, '10000000-0000-4000-8000-000000000001', now() - INTERVAL '5 days', '10000000-0000-4000-8000-000000000001', now())
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- Parametrizações (linha única, id = 1) e categoria das oficinas
-- -----------------------------------------------------------------------------
INSERT INTO "parametros_sistema" ("id", "anoLetivoInicio", "anoLetivoFim", "limiteFaltasPercentual", "categoriasOficina", "idadeMinimaMatricula", "idadeMaximaMatricula", "maxOficinasPorCrianca", "atualizadoPorId", "updatedAt") VALUES
  (1, make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int, 2, 1), make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int, 12, 15), 25, ARRAY['Esporte', 'Educação', 'Arte'], 6, 15, 3, '10000000-0000-4000-8000-000000000001', now())
ON CONFLICT DO NOTHING;

UPDATE "oficinas" SET "categoria" = CASE "slug"
    WHEN 'judo' THEN 'Esporte'
    WHEN 'reforco-pedagogico' THEN 'Educação'
    ELSE 'Arte'
  END
WHERE "categoria" IS NULL AND "id" IN (
  '30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002',
  '30000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000004');

-- Tokens de recuperação de senha e chaves de integração não têm carga de teste:
-- guardam hashes de segredos e são criados pela API (POST /auth/esqueci-senha e
-- npm run integracao:chave no backend).

-- -----------------------------------------------------------------------------
-- Auditoria (somente inserção — trigger bloqueia UPDATE/DELETE)
-- -----------------------------------------------------------------------------
INSERT INTO "auditoria" ("id", "acao", "entidade", "entidadeId", "descricao", "alteracoes", "usuarioId") VALUES
  ('56000000-0000-4000-8000-000000000001', 'CRIAR', 'crianca', '50000000-0000-4000-8000-000000000008', 'Cadastro de criança (carga de teste).', NULL, '10000000-0000-4000-8000-000000000001'),
  ('56000000-0000-4000-8000-000000000002', 'EDITAR', 'crianca', '50000000-0000-4000-8000-000000000003', 'Troca de turma (carga de teste).',
   '{"turmaId": {"de": "20000000-0000-4000-8000-000000000002", "para": "20000000-0000-4000-8000-000000000001"}}', '10000000-0000-4000-8000-000000000001'),
  ('56000000-0000-4000-8000-000000000003', 'LOGIN', 'usuario', '10000000-0000-4000-8000-000000000002', NULL, NULL, '10000000-0000-4000-8000-000000000002')
ON CONFLICT DO NOTHING;

COMMIT;
