SELECT count(*) AS orders, CAST(sum(amount) AS DECIMAL(12,2)) AS revenue
FROM sales
