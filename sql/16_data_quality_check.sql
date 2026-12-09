-- =====================================================================
-- Q16 · 数据质量复检（取数前置检查）
-- 业务目的：每份分析开始前，先确认表是干净的——行数、主键唯一性、
--          空值、负值、越界值、枚举域异常。任何一项不为 0，后续结论都不可信。
-- 表：data（MySQL 8.0，已由 src/clean.py 清洗入库）
-- 说明：原始 CSV 中 TotalCharges 有 11 条空值，已在清洗阶段按
--      「月租 × 在网月数」回填，因此本查询的 blank_total_charges 应为 0；
--      若不为 0，说明入库流程有遗漏。
-- =====================================================================

SELECT
    COUNT(*)                                                      AS total_rows,
    COUNT(DISTINCT customerID)                                    AS distinct_customers,
    COUNT(*) - COUNT(DISTINCT customerID)                         AS dup_customer_ids,
    SUM(TotalCharges IS NULL)                                     AS blank_total_charges,
    SUM(MonthlyCharges < 0)                                       AS negative_monthly,
    SUM(tenure < 0 OR tenure > 72)                                AS tenure_out_of_range,
    SUM(Churn NOT IN (0, 1))                                      AS invalid_churn_flags,
    SUM(Contract NOT IN ('Month-to-month', 'One year', 'Two year')) AS invalid_contract_values
FROM data;
