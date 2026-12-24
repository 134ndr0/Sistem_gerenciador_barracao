CREATE OR REPLACE PACKAGE BODY          pk_clie IS

function fkg_pessoa_id( en_clie_id in clie.clie_id%type ) return number IS
   vn_pessoa_id pessoa.pessoa_id%type;
BEGIN
   select cl.pessoa_id
     into vn_pessoa_id
     from clie cl
    where cl.clie_id = en_clie_id;

   return( vn_pessoa_id );

EXCEPTION
   when no_data_found then
      return( null );

   when others then
      raise_application_error( -20000, 'PK_CLIE.FKG_PESSOA_ID. Erro.: '||sqlerrm );

END fkg_pessoa_id;

END pk_clie;
/
