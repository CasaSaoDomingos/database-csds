-- Verificação pós-carga: versão do servidor, migrations aplicadas, contagem por tabela
-- e testes das regras que vivem no banco (CHECKs e triggers). Executado pelo
-- scripts/executar-do-zero.mjs via psql dentro do container (ON_ERROR_STOP=1).

\echo '== Versão do PostgreSQL'
SELECT version();

\echo '== Migrations aplicadas (_prisma_migrations)'
SELECT migration_name, finished_at IS NOT NULL AS aplicada
FROM _prisma_migrations ORDER BY migration_name;

\echo '== Registros por tabela'
SELECT tabela, registros FROM (
  SELECT 'usuarios' AS tabela, count(*) AS registros FROM usuarios
  UNION ALL SELECT 'turmas', count(*) FROM turmas
  UNION ALL SELECT 'oficinas', count(*) FROM oficinas
  UNION ALL SELECT 'escolaridades', count(*) FROM escolaridades
  UNION ALL SELECT 'tipos_moradia', count(*) FROM tipos_moradia
  UNION ALL SELECT 'restricoes_alimentares', count(*) FROM restricoes_alimentares
  UNION ALL SELECT 'criancas', count(*) FROM criancas
  UNION ALL SELECT 'criancas_restricoes_alimentares', count(*) FROM criancas_restricoes_alimentares
  UNION ALL SELECT 'responsaveis', count(*) FROM responsaveis
  UNION ALL SELECT 'criancas_responsaveis', count(*) FROM criancas_responsaveis
  UNION ALL SELECT 'matriculas_oficinas', count(*) FROM matriculas_oficinas
  UNION ALL SELECT 'horarios_recorrentes', count(*) FROM horarios_recorrentes
  UNION ALL SELECT 'horarios_professores', count(*) FROM horarios_professores
  UNION ALL SELECT 'dias_nao_letivos', count(*) FROM dias_nao_letivos
  UNION ALL SELECT 'sessoes_oficina', count(*) FROM sessoes_oficina
  UNION ALL SELECT 'sessoes_professores', count(*) FROM sessoes_professores
  UNION ALL SELECT 'presencas', count(*) FROM presencas
  UNION ALL SELECT 'justificativas', count(*) FROM justificativas
  UNION ALL SELECT 'registros_aula', count(*) FROM registros_aula
  UNION ALL SELECT 'relatorios_comportamento', count(*) FROM relatorios_comportamento
  UNION ALL SELECT 'historico_aluno', count(*) FROM historico_aluno
  UNION ALL SELECT 'transferencias_turma', count(*) FROM transferencias_turma
  UNION ALL SELECT 'registros_nutricionais', count(*) FROM registros_nutricionais
  UNION ALL SELECT 'alertas_nutricionais', count(*) FROM alertas_nutricionais
  UNION ALL SELECT 'auditoria', count(*) FROM auditoria
  UNION ALL SELECT 'sessoes_usuario', count(*) FROM sessoes_usuario
  UNION ALL SELECT 'tokens_recuperacao_senha', count(*) FROM tokens_recuperacao_senha
  UNION ALL SELECT 'parametros_sistema', count(*) FROM parametros_sistema
  UNION ALL SELECT 'chaves_integracao', count(*) FROM chaves_integracao
  UNION ALL SELECT 'eventos_integracao', count(*) FROM eventos_integracao
  UNION ALL SELECT 'planos_alimentares', count(*) FROM planos_alimentares
  UNION ALL SELECT 'metas_nutricionais', count(*) FROM metas_nutricionais
) t ORDER BY tabela;

\echo '== Sessões por status'
SELECT status, count(*) FROM sessoes_oficina GROUP BY status ORDER BY status;

\echo '== Presenças por status'
SELECT status, count(*) FROM presencas GROUP BY status ORDER BY status;

\echo '== Relatos de comportamento por andamento'
SELECT status, count(*) FROM relatorios_comportamento GROUP BY status ORDER BY status;

\echo '== Integridade: nenhuma presença de criança sem matrícula ATIVA na oficina'
SELECT count(*) AS presencas_sem_matricula
FROM presencas p
JOIN sessoes_oficina s ON s.id = p."sessaoId"
WHERE NOT EXISTS (
  SELECT 1 FROM matriculas_oficinas m
  WHERE m."criancaId" = p."criancaId" AND m."oficinaId" = s."oficinaId" AND m.status = 'ATIVA'
);

\echo '== Regras do banco (cada bloco DEVE ser recusado)'
DO $$
DECLARE
  rejeitado boolean;
BEGIN
  -- 1. Comportamento fora da faixa 1..5
  BEGIN
    UPDATE presencas SET comportamento = 9 WHERE id = (SELECT id FROM presencas WHERE status = 'PRESENTE' LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK presencas_comportamento_faixa não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK presencas_comportamento_faixa recusou comportamento = 9';

  -- 2. Comportamento em quem faltou
  BEGIN
    UPDATE presencas SET comportamento = 3 WHERE id = (SELECT id FROM presencas WHERE status = 'FALTOU' LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK presencas_comportamento_so_presente não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK presencas_comportamento_so_presente recusou estrelas para FALTOU';

  -- 3. Auditoria imutável
  BEGIN
    DELETE FROM auditoria WHERE id = (SELECT id FROM auditoria LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN raise_exception THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'trigger auditoria_imutavel não bloqueou'; END IF;
  RAISE NOTICE 'OK: trigger auditoria_imutavel recusou DELETE';

  -- 4. Texto do relato de comportamento imutável
  BEGIN
    UPDATE relatorios_comportamento SET texto = 'Texto alterado indevidamente.' WHERE id = (SELECT id FROM relatorios_comportamento LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN raise_exception THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'trigger relatorio_comportamento_imutavel não bloqueou'; END IF;
  RAISE NOTICE 'OK: trigger relatorio_comportamento_imutavel recusou mudar o texto';

  -- 5. Relato com texto curto demais
  BEGIN
    INSERT INTO relatorios_comportamento (id, texto, "criancaId", "sessaoId", "professorId")
    SELECT gen_random_uuid(), 'curto', "criancaId", "sessaoId", "professorId" FROM relatorios_comportamento LIMIT 1;
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK relatorios_comportamento_texto_minimo não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK relatorios_comportamento_texto_minimo recusou texto com menos de 10 caracteres';

  -- 6. Parametrizações: uma linha só (id = 1)
  BEGIN
    INSERT INTO parametros_sistema (id, "updatedAt") VALUES (2, now());
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK parametros_sistema_linha_unica não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK parametros_sistema_linha_unica recusou uma segunda linha';

  -- 7. Limite de faltas entre 0 e 100
  BEGIN
    UPDATE parametros_sistema SET "limiteFaltasPercentual" = 150 WHERE id = 1;
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK parametros_sistema_limite_faltas não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK parametros_sistema_limite_faltas recusou 150%%';

  -- 8. Só um plano alimentar ativo por criança
  BEGIN
    INSERT INTO planos_alimentares (id, "criancaId", orientacoes, "vigenteDe", ativo, "updatedAt")
    SELECT gen_random_uuid(), "criancaId", 'Segundo plano ativo.', CURRENT_DATE, true, now() FROM planos_alimentares WHERE ativo LIMIT 1;
    rejeitado := false;
  EXCEPTION WHEN unique_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'índice planos_alimentares_um_ativo_por_crianca não bloqueou'; END IF;
  RAISE NOTICE 'OK: índice planos_alimentares_um_ativo_por_crianca recusou um segundo plano ativo';

  -- 9. Vigência do plano: fim não pode ser antes do início
  BEGIN
    UPDATE planos_alimentares SET "vigenteAte" = "vigenteDe" - 1 WHERE id = (SELECT id FROM planos_alimentares LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK planos_alimentares_vigencia não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK planos_alimentares_vigencia recusou fim antes do início';

  -- 10. Meta nutricional com valor-alvo positivo
  BEGIN
    UPDATE metas_nutricionais SET "valorAlvo" = 0 WHERE id = (SELECT id FROM metas_nutricionais LIMIT 1);
    rejeitado := false;
  EXCEPTION WHEN check_violation THEN rejeitado := true;
  END;
  IF NOT rejeitado THEN RAISE EXCEPTION 'CHECK metas_nutricionais_valor_alvo não bloqueou'; END IF;
  RAISE NOTICE 'OK: CHECK metas_nutricionais_valor_alvo recusou valor-alvo 0';

  -- 11. Mudar só o andamento do relato É permitido (a transação é desfeita no fim)
  UPDATE relatorios_comportamento SET status = 'LIDO' WHERE status = 'NOVO';
  RAISE NOTICE 'OK: mudança de andamento do relato permitida';

  RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'rollback-intencional';
EXCEPTION WHEN raise_exception THEN
  IF SQLERRM <> 'rollback-intencional' THEN RAISE; END IF;
  RAISE NOTICE 'Todas as regras do banco conferidas (alterações de teste desfeitas).';
END $$;
