CREATE OR REPLACE PACKAGE pk_dashboard IS
--
-- Dashboard "Análise do barracão" (página 54 do APEX).
-- Região PL/SQL Dynamic Content: pk_dashboard.pkb_html_analise;
--
-- Mostra faturado, recebido, a receber e atrasado, o faturamento dos
-- últimos 12 meses, os maiores clientes do período, o a receber por
-- tempo de atraso e os maiores devedores. O filtro de período (este mês,
-- mês passado, últimos 3 meses, ano) roda no navegador, sem recarregar.
--
   PROCEDURE pkb_html_analise;
--
END pk_dashboard;
/
