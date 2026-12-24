CREATE OR REPLACE PACKAGE pk_usuario IS

function fkg_autentica( p_username  in  varchar2
                      , p_password  in  varchar2
                      ) return boolean;

procedure pkb_incluir( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                     , ev_nome       in         usuario.nome%type
                     , ev_senha      in         varchar2
                     , sv_sistema    out nocopy varchar2
                     , sv_processo   out nocopy varchar2
                     , sv_msg_erro   out nocopy varchar2
                     , sn_cd_erro    out nocopy number
                     );

procedure pkb_alter_senha( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                         , ev_senha      in         varchar2
                         , sv_sistema    out nocopy varchar2
                         , sv_processo   out nocopy varchar2
                         , sv_msg_erro   out nocopy varchar2
                         , sn_cd_erro    out nocopy number
                         );

procedure pkb_alter_sit( ev_cd_usu_bd  in         usuario.cd_usu_bd%type
                       , en_sit        in         usuario.sit%type
                       , sv_sistema    out nocopy varchar2
                       , sv_processo   out nocopy varchar2
                       , sv_msg_erro   out nocopy varchar2
                       , sn_cd_erro    out nocopy number
                       );
END pk_usuario;
/
