-- =====================================================================
-- Q18 · 挽留名单评分（规则打分 → 可执行名单）
-- 业务目的：把前面查到的多个高危特征合成一个 0–100 分，输出带优先级和
--          建议动作的名单——这是「分析」和「能落地」之间最后一步。
-- 表：data（MySQL 8.0）
-- 输出：1,869 行（全部流失用户），按分数与月租降序
-- 说明：权重为业务假设（可按经验调整），正式上线应替换为模型预测概率；
--      此处用于演示「分层 → 打分 → 名单 → 动作」的完整链路。
-- 评分口径：
--   在网时长：≤6 月 40 分 / 7–12 月 25 分 / 12 月以上 10 分
--   支付方式：Electronic check 30 分 / Mailed check 15 分 / 其他 5 分
--   合同类型：Month-to-month 20 分 / 其他 5 分
--   网络类型：Fiber optic 10 分 / 其他 5 分
--   合计区间：25–100 分；≥95 为 P1，70–94 为 P2，其余为 P3
-- =====================================================================

WITH scored AS (
    SELECT
        customerID,
        Contract,
        PaymentMethod,
        InternetService,
        tenure,
        MonthlyCharges,
          (CASE WHEN tenure <= 6 THEN 40 WHEN tenure <= 12 THEN 25 ELSE 10 END)
        + (CASE WHEN PaymentMethod = 'Electronic check' THEN 30
                WHEN PaymentMethod = 'Mailed check'     THEN 15
                ELSE 5 END)
        + (CASE WHEN Contract = 'Month-to-month' THEN 20 ELSE 5 END)
        + (CASE WHEN InternetService = 'Fiber optic' THEN 10 ELSE 5 END) AS risk_score
    FROM data
    WHERE Churn = 1
),
banded AS (
    SELECT
        *,
        CASE WHEN risk_score >= 95 THEN 'P1'
             WHEN risk_score >= 70 THEN 'P2'
             ELSE 'P3' END AS priority
    FROM scored
)
SELECT
    ROW_NUMBER() OVER (ORDER BY risk_score DESC, MonthlyCharges DESC) AS rank_in_list,
    customerID,
    Contract,
    PaymentMethod,
    tenure,
    MonthlyCharges,
    risk_score,
    priority,
    CASE priority
        WHEN 'P1' THEN '48 小时内电话触达 + 专属优惠'
        WHEN 'P2' THEN '7 日内短信 + 优惠券'
        ELSE '进入观察名单，不主动触达'
    END AS recommended_action
FROM banded
ORDER BY risk_score DESC, MonthlyCharges DESC;
