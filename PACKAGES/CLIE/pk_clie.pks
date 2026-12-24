CREATE OR REPLACE PACKAGE          pk_clie IS

  -- Author  : LEANDRO COELHO
  -- Created : 05/03/2026 19:59:05
  -- Purpose :

function fkg_pessoa_id( en_clie_id in clie.clie_id%type ) return number;

END pk_clie;
/
