SELECT k.RegioS, k.year, p.price, i.income_k,
       CASE WHEN i.income_k > 0 THEN p.price / (1000.0 * i.income_k) END AS ratio
FROM panel_keys AS k
LEFT JOIN prices AS p ON p.RegioS = k.RegioS AND p.year = k.year
LEFT JOIN incomes AS i ON i.RegioS = k.RegioS AND i.year = k.year
ORDER BY k.RegioS, k.year;
