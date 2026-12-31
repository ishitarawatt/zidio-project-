-- V5: job codes come from a sequence instead of "row count + 1", which could give
-- two simultaneous requests the same code. Starts after the highest code in use.
CREATE SEQUENCE work_order_code_seq;

SELECT setval('work_order_code_seq', GREATEST(m.highest, 1), m.highest > 0)
FROM (SELECT COALESCE(MAX(split_part(code, '-', 3)::bigint), 0) AS highest
      FROM work_orders
      WHERE code ~ '^WO-[0-9]+-[0-9]+$') AS m;
