-- =====================================================================
-- Q17 · 流失贡献度分解（结构归因）
-- 业务目的：回答「流失的 1,869 人是从哪来的」，而不是只看哪组流失率高。
--          用「人数占比 × 流失率」拆出每个群体的贡献份额，再算 lift，
--          区分「高危但小众」和「高危且量大」——后者才是优先级。
-- 表：data（MySQL 8.0）
-- 输出：12 行（3 种合同 × 4 种支付方式），按贡献人数降序
-- =====================================================================

WITH seg AS (
    SELECT
        Contract,
        PaymentMethod,
        COUNT(*)   AS users,
        SUM(Churn) AS churned
    FROM data
    GROUP BY Contract, PaymentMethod
),
tot AS (
    SELECT
        COUNT(*)   AS total_users,
        SUM(Churn) AS total_churn
    FROM data
)
SELECT
    s.Contract,
    s.PaymentMethod,
    s.users,
    s.churned,
    ROUND(s.churned / s.users * 100, 2)                       AS churn_rate_pct,
    ROUND(s.users   / t.total_users * 100, 2)                 AS share_of_users_pct,
    ROUND(s.churned / t.total_churn * 100, 2)                 AS share_of_churn_pct,
    -- lift = 该群体流失率 / 整体流失率；>1 表示高于平均
    ROUND((s.churned / s.users) / (t.total_churn / t.total_users), 2) AS lift
FROM seg s
CROSS JOIN tot t
ORDER BY s.churned DESC;
