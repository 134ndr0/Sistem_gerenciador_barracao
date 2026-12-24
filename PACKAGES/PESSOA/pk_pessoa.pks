CREATE OR REPLACE PACKAGE          pk_pessoa IS

  -- Author  : LEANDRO COELHO
  -- Created : 05/03/2026 20:05:41
  -- Purpose :

function fkg_nome( en_pessoa_id in pessoa.pessoa_id%type ) return varchar2;

END pk_pessoa;
/
