-- CASE DE LIBERAÇÕES DE CRÉDITO REAL

-- Os códigos foram inicialmente desenvolvidos em MySQL mas agora adaptados para Postgres

-- ================================
-- Versão 2 - COM CTE e otimizada -- 29/09/2025
-- ================================
WITH base AS (
    SELECT 
        a.*,
        -- taxa de juros ajustada pela periodicidade
        CASE a.periodicidade_normal
            WHEN 'A' THEN (POWER(1 + a.tx_juros_normal / 100.0, 1.0/12) - 1) * 100
            WHEN 'M' THEN a.tx_juros_normal
            ELSE a.tx_juros_normal
        END AS tx_juros_base
    FROM exercises.base_liberacoes a
),
risco AS (
SELECT DISTINCT
    faixa_risco::text AS faixa_risco,
    REPLACE(faixa_risco, 'NC', '9_NC') AS faixa_risco_norm,
    CAST(SPLIT_PART(faixa_risco, '_', 2) AS INTEGER) AS faixa_risco_1, -- pega o número
    SPLIT_PART(faixa_risco, '_', 1) AS faixa_risco_2                   -- pega a letra 'NC'
FROM exercises.base_liberacoes
),
final AS (
    SELECT 
        b.data_liber,
        b.cod_posto_legado AS cod_agencia,
        b.titulo,
        b.cpf_cnpj,
        b.conta,
        split_part(b.codigo_carteira, '-', array_length(string_to_array(b.codigo_carteira, '-'), 1)) AS cod_carteira,
        b.composicao,
        b.codigo_produto AS cod_produto,
        b.canal,
        b.vlr_financiado,
        b.periodicidade_normal,
        r.faixa_risco_norm AS faixa_risco,
        b.qtd_parc,
        b.indexador_normal,
        b.pre_pos,
        DATE(b.data_liber) AS inicio_do_mes,
        c.cdi_am,
        c.tr_am,
        -- regra final de cálculo do juro
        COALESCE(
            CASE 
                WHEN b.pre_pos = 'Pós' AND b.indexador_normal = 'CDI' THEN b.tx_juros_base + c.cdi_am
                WHEN b.pre_pos = 'Pós' AND b.indexador_normal = 'TR'  THEN b.tx_juros_base + c.tr_am
                WHEN b.pre_pos = 'Pré'                                THEN b.tx_juros_base
            END,
            b.tx_juros_base
        ) AS tx_juros_normal_calc,
        r.faixa_risco_1,
        r.faixa_risco_2
    FROM base b
    LEFT JOIN risco r 
        ON r.faixa_risco = b.faixa_risco
    LEFT JOIN exercises.cdi_historico c
        ON TO_DATE(c.ano_mes || '01', 'YYYYMMDD') = DATE_TRUNC('month', b.data_liber)
)
SELECT * FROM final;


    
-- ================================
-- Versão 1 - SEM CTE e não otimizada -- 20/12/2024
-- ================================
-- Nesse cenário, fiz primeiro sem CTE, pois a versão do banco utilizado na época não permitia o uso, daí tive que fazer assim mesmo
SELECT
    data_liber,
    cod_posto_legado AS cod_agencia,
    titulo,
    cpf_cnpj,
    conta,
    SUBSTRING_INDEX(codigo_carteira, '-', -1) AS cod_carteira,
    composicao,
    codigo_produto AS cod_produto,
    canal,
    vlr_financiado,
    periodicidade_normal,
    CASE
        /* Calcula a taxa de juros normal, com base na periodicidade:
           'A' = anual, 'M' = mensal */
        WHEN periodicidade_normal = 'A' 
            THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100
        WHEN periodicidade_normal = 'M' 
            THEN tx_juros_normal
        ELSE tx_juros_normal
    END AS tx_juros_normal,
    REPLACE(faixa_risco, 'NC', '9_NC') AS faixa_risco,
    qtd_parc,
    indexador_normal,
    pre_pos,
    DATE_FORMAT(data_liber, '%Y-%m-01') AS inicio_do_mes,
    cdi_am,
    tr_am,
    CASE
        -- Calcula a taxa de juros pós (com CDI) dependendo da periodicidade e se CDI é NULL
        WHEN pre_pos = 'Pós' AND indexador_normal = 'CDI' THEN
            CASE
                WHEN cdi_am IS NULL THEN
                    CASE
                        WHEN periodicidade_normal = 'A' 
                            THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100
                        ELSE tx_juros_normal
                    END
                ELSE
                    CASE
                        WHEN periodicidade_normal = 'A' 
                            THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100 + cdi_am
                        WHEN periodicidade_normal = 'M' 
                            THEN tx_juros_normal + cdi_am
                        ELSE tx_juros_normal
                    END
            END
        -- Calcula a taxa de juros pós (com TR) dependendo da periodicidade e se TR é NULL
        WHEN pre_pos = 'Pós' AND indexador_normal = 'TR' THEN
            CASE
                WHEN tr_am IS NULL THEN
                    CASE
                        WHEN periodicidade_normal = 'A' 
                            THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100
                        ELSE tx_juros_normal
                    END
                ELSE
                    CASE
                        WHEN periodicidade_normal = 'A' 
                            THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100 + tr_am
                        WHEN periodicidade_normal = 'M' 
                            THEN tx_juros_normal + tr_am
                        ELSE tx_juros_normal
                    END
            END
        -- Calcula a taxa de juros caso seja pré-fixado
        WHEN pre_pos = 'Pré' THEN
            CASE
                WHEN periodicidade_normal = 'A' 
                    THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100
                WHEN periodicidade_normal = 'M' 
                    THEN tx_juros_normal
                ELSE tx_juros_normal
            END
        -- Se não for nenhum dos casos anteriores, calcula pela periodicidade normal
        ELSE
            CASE
                WHEN periodicidade_normal = 'A' 
                    THEN (POWER(1 + tx_juros_normal / 100, 1 / 12) - 1) * 100
                WHEN periodicidade_normal = 'M' 
                    THEN tx_juros_normal
                ELSE tx_juros_normal
            END
    END AS tx_juros_normal_calc,
    CAST(SUBSTRING_INDEX(REPLACE(faixa_risco, 'NC', '9_NC'), '_', -1) AS UNSIGNED) AS faixa_risco_1,
    SUBSTRING_INDEX(REPLACE(faixa_risco, 'NC', '9_NC'), '_', -1) AS faixa_risco_2
FROM exercises.base_liberacoes
LEFT JOIN cdi_historico
    ON STR_TO_DATE(CONCAT(ano_mes, '01'), '%Y%m%d') = DATE_FORMAT(data_liber, '%Y-%m-01');
