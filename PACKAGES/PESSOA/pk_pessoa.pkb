CREATE OR REPLACE PACKAGE BODY          pk_pessoa IS

function fkg_nome( en_pessoa_id in pessoa.pessoa_id%type ) return varchar2 IS
   vv_nome pessoa.nome%type;
BEGIN
   select pe.nome
     into vv_nome
     from pessoa pe
    where pe.pessoa_id = en_pessoa_id;

   return( vv_nome );

EXCEPTION
   when no_data_found then
      return( null );

   when others then
      raise_application_error( -20000, 'PK_PESSOA.FKG_NOME. Erro.: '||sqlerrm );

END fkg_nome;

END pk_pessoa;
/
