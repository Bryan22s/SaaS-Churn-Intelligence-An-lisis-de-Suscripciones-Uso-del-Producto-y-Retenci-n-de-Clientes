/* ============================================================================
   CONSULTAS ANALÍTICAS – PROYECTO SaaS CHURN INTELLIGENCE
   Estas consultas se usan para calcular métricas clave de MRR, churn,
   segmentos de riesgo, uso del producto y soporte.
   Base de datos: ravenstack_saas
   ========================================================================== */


/* ============================================================================
   0) Vista de apoyo: estado de las cuentas
   - Crea una vista con la información básica de cada cuenta
     y su flag de churn, para reutilizar en otras consultas.
   ========================================================================== */

CREATE OR REPLACE VIEW v_accounts_status AS
SELECT 
    a.account_id,
    a.account_name,
    a.industry,
    a.country,
    a.plan_tier,
    a.signup_date,
    a.seats,
    a.is_trial,
    a.churn_flag
FROM accounts a;


/* ============================================================================
   1) MRR total, MRR churn y Revenue Churn Rate por mes
   - Calcula el MRR activo por mes (mrr_start) a partir de start_date.
   - Calcula el MRR perdido por churn por mes (mrr_churn) usando end_date
     solo donde churn_flag = TRUE.
   - Obtiene el revenue_churn_rate = mrr_churn / mrr_start para cada mes.
   ========================================================================== */

WITH monthly_subs AS ( 
    SELECT
        date_trunc('month', start_date::date) AS month,
        SUM(mrr_amount) AS mrr_start
    FROM subscriptions
    GROUP BY 1
),
monthly_churn AS (
    SELECT
        date_trunc('month', end_date::date) AS month,
        SUM(mrr_amount) AS mrr_churn
    FROM subscriptions
    WHERE churn_flag = TRUE
    GROUP BY 1
)
SELECT
    ms.month,
    ms.mrr_start,
    COALESCE(mc.mrr_churn, 0) AS mrr_churn,
    CASE 
        WHEN ms.mrr_start = 0 THEN 0
        ELSE COALESCE(mc.mrr_churn, 0) / ms.mrr_start
    END AS revenue_churn_rate
FROM monthly_subs ms
LEFT JOIN monthly_churn mc
    ON ms.month = mc.month
ORDER BY ms.month;


/* ============================================================================
   2) Logo churn – número de cuentas churned por mes
   - Cuenta cuántas cuentas aparecen en churn_events por mes.
   - Sirve para ver la evolución del churn de clientes (no de ingresos).
   ========================================================================== */

SELECT
    date_trunc('month', churn_date::date) AS month,
    COUNT(*) AS churned_accounts
FROM churn_events
GROUP BY 1
ORDER BY 1;


/* ============================================================================
   3) Churn por plan_tier e industry (segmentos de riesgo)
   - Une subscriptions y accounts para analizar churn por combinación
     de plan (Basic/Pro/Enterprise) e industria (FinTech, DevTools, etc.).
   - Calcula:
       * churned_accounts: nº de cuentas con churn_flag = TRUE
       * total_accounts: nº total de cuentas en el segmento
       * churn_rate: churned_accounts / total_accounts
   - Ordena de mayor a menor churn_rate para identificar segmentos críticos.
   ========================================================================== */

SELECT
    s.plan_tier,
    a.industry,
    COUNT(DISTINCT s.account_id) FILTER (WHERE s.churn_flag = TRUE) AS churned_accounts,
    COUNT(DISTINCT s.account_id) AS total_accounts,
    CASE 
        WHEN COUNT(DISTINCT s.account_id) = 0 THEN 0
        ELSE COUNT(DISTINCT s.account_id) FILTER (WHERE s.churn_flag = TRUE)::decimal
             / COUNT(DISTINCT s.account_id)
    END AS churn_rate
FROM subscriptions s
JOIN accounts a 
    ON s.account_id = a.account_id
GROUP BY s.plan_tier, a.industry
ORDER BY churn_rate DESC;


/* ============================================================================
   4) Uso del producto vs churn
   - Agrega el uso total del producto por cuenta (total_usage_events)
     a partir de feature_usage + subscriptions.
   - Compara el uso medio entre cuentas churned y no churned.
   - Resultado:
       * churn_flag (FALSE/TRUE)
       * avg_usage_events: promedio de eventos de uso por grupo
   ========================================================================== */

WITH usage_per_account AS (
    SELECT
        s.account_id,
        SUM(f.usage_count) AS total_usage_events
    FROM feature_usage f
    JOIN subscriptions s 
        ON f.subscription_id = s.subscription_id
    GROUP BY s.account_id
)
SELECT
    a.churn_flag,
    AVG(u.total_usage_events) AS avg_usage_events
FROM v_accounts_status a
LEFT JOIN usage_per_account u
    ON a.account_id = u.account_id
GROUP BY a.churn_flag;


/* ============================================================================
   5) Soporte vs churn
   - Agrega información de soporte por cuenta:
       * ticket_count: nº de tickets abiertos
       * avg_resolution_time: tiempo medio de resolución (horas)
       * avg_csat: satisfacción promedio
   - Compara estos promedios entre cuentas churned y no churned.
   ========================================================================== */

WITH tickets_per_account AS (
    SELECT
        account_id,
        COUNT(*) AS ticket_count,
        AVG(resolution_time_hours) AS avg_resolution_time,
        AVG(satisfaction_score) AS avg_csat
    FROM support_tickets
    GROUP BY account_id
)
SELECT
    a.churn_flag,
    AVG(t.ticket_count) AS avg_ticket_count,
    AVG(t.avg_resolution_time) AS avg_resolution_time,
    AVG(t.avg_csat) AS avg_csat
FROM v_accounts_status a
LEFT JOIN tickets_per_account t
    ON a.account_id = t.account_id
GROUP BY a.churn_flag;
