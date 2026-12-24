CREATE OR REPLACE PACKAGE BODY pk_usuario IS


function fkg_hash( ev_senha  in  varchar2
                 , ev_salt   in  varchar2
                 ) return varchar2 is

   vv_hash  varchar2(128);

BEGIN
   select rawtohex( standard_hash( ev_salt || ev_senha, 'SHA512' ) )
     into vv_hash
     from dual;

   return (vv_hash);

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_USUARIO.FKG_HASH. ERRO.: '||sqlerrm);

END fkg_hash;

function fkg_autentica( p_username  in  varchar2
                      , p_password  in  varchar2
                      ) return boolean is

   vv_senha_hash  usuario.senha_hash%type;
   vv_salt        usuario.salt%type;

BEGIN
   select us.senha_hash
        , us.salt
     into vv_senha_hash
        , vv_salt
     from usuario us
    where us.cd_usu_bd = upper( trim( p_username ) )
      and us.sit       = 1; --ATIVO

   return ( vv_senha_hash = fkg_hash( p_password, vv_salt ) );

EXCEPTION
   when no_data_found then
      return(false);

   when others then
      raise_application_error( -20000, 'PK_USUARIO.FKG_AUTENTICA. ERRO.: '||sqlerrm);

END fkg_autentica;

procedure pkb_incluir( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                     , ev_nome       in         usuario.nome%type
                     , ev_senha      in         varchar2
                     , sv_sistema    out nocopy varchar2
                     , sv_processo   out nocopy varchar2
                     , sv_msg_erro   out nocopy varchar2
                     , sn_cd_erro    out nocopy number
                     ) is

   vn_exst_usu  number(1);

   vv_salt      usuario.salt%type;
   vv_hash      varchar2(200);

   ve_erro_local  exception;
BEGIN
   if trim( ev_cd_usu_bd ) is null or ev_senha is null then
      sn_cd_erro  := 1;
      sv_msg_erro := 'Usuário e senha são obrigatórios. Verifique!';
      raise ve_erro_local;
   end if;

   if length( ev_senha ) < 8 then
      sn_cd_erro  := 1;
      sv_msg_erro := 'A senha deve ter no mínimo 8 caracteres. Verifique!';
      raise ve_erro_local;
   end if;

   begin
      select 1
        into vn_exst_usu
        from usuario us
       where us.cd_usu_bd = upper( trim( ev_cd_usu_bd ) );

   exception
      when no_data_found then
         null;

      when others then
         if sn_cd_erro is null then
            sn_cd_erro := 90000;
         end if;
         raise;
   end;

   if vn_exst_usu = 1 then --JA EXISTE USUARIO COM ESSE LOGIN
      sn_cd_erro  := 1;
      sv_msg_erro := 'Já existe um usuário com este login. Verifique!';
      raise ve_erro_local;
   end if;

   vv_salt := dbms_random.string( 'X', 32 );

   begin
      vv_hash := fkg_hash( ev_senha, vv_salt );

      insert into usuario ( cd_usu_bd
                          , nome
                          , senha_hash
                          , salt
                          )
                   values ( upper( trim( ev_cd_usu_bd ) )
                          , ev_nome
                          , vv_hash
                          , vv_salt
                          );

   exception
      when others then
         rollback;
         if sn_cd_erro is null then
            sn_cd_erro := 90100;
         end if;
         raise;
   end;

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_INCLUIR';

   when others then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_INCLUIR';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_incluir;

procedure pkb_alter_senha( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                         , ev_senha      in         varchar2
                         , sv_sistema    out nocopy varchar2
                         , sv_processo   out nocopy varchar2
                         , sv_msg_erro   out nocopy varchar2
                         , sn_cd_erro    out nocopy number
                         ) is

   vn_usuario_id usuario.usuario_id%type;

   vv_salt  usuario.salt%type;
   vv_hash  varchar2(200);

   ve_erro_local  exception;
BEGIN
   if ev_senha is null or length( ev_senha ) < 8 then
      sn_cd_erro  := 1;
      sv_msg_erro := 'A senha deve ter no mínimo 8 caracteres. Verifique!';
      raise ve_erro_local;
   end if;

   vv_salt := dbms_random.string( 'X', 32 );

   begin
      select us.usuario_id
        into vn_usuario_id
        from usuario us
       where us.cd_usu_bd = ev_cd_usu_bd;

   exception
      when no_data_found then
         sv_msg_erro := 'Nenhum usuário encontrado com este login. Verifique!';
         sn_cd_erro  := 1;
         raise ve_erro_local;

      when others then
         if sn_cd_erro is null then
            sn_cd_erro := 90090;
         end if;
         raise;
   end;

   begin
      vv_hash := fkg_hash( ev_senha, vv_salt );

      update usuario us
         set us.senha_hash = vv_hash
           , us.salt       = vv_salt
       where us.usuario_id = vn_usuario_id;

   exception
      when others then
         rollback;
         if sn_cd_erro is null then
            sn_cd_erro := 90100;
         end if;
         raise;
   end;

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_ALTER_SENHA';

   when others then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_ALTER_SENHA';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_alter_senha;

procedure pkb_alter_sit( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                       , en_sit        in         usuario.sit%type
                       , sv_sistema    out nocopy varchar2
                       , sv_processo   out nocopy varchar2
                       , sv_msg_erro   out nocopy varchar2
                       , sn_cd_erro    out nocopy number
                       ) is

   ve_erro_local  exception;
BEGIN
   if nvl( en_sit, -1 ) not in ( 0, 1 ) then --0 INATIVO, 1 ATIVO
      sn_cd_erro  := 1;
      sv_msg_erro := 'Situação inválida. Informe 0 (inativo) ou 1 (ativo). Verifique!';
      raise ve_erro_local;
   end if;

   begin
      update usuario us
         set us.sit       = en_sit
       where us.cd_usu_bd = upper( trim( ev_cd_usu_bd ) );

   exception
      when others then
         rollback;
         if sn_cd_erro is null then
            sn_cd_erro := 90100;
         end if;
         raise;
   end;

   if sql%rowcount = 0 then --USUARIO NAO ENCONTRADO
      sn_cd_erro  := 1;
      sv_msg_erro := 'Usuário não encontrado. Verifique!';
      raise ve_erro_local;
   end if;

EXCEPTION
   when ve_erro_local then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_ALTER_SIT';

   when others then
      sv_sistema    := 'CAFRUTAS';
      sv_processo   := 'PK_USUARIO.PKB_ALTER_SIT';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_alter_sit;

END pk_usuario;
/
