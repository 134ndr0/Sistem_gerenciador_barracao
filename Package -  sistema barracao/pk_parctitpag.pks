CREATE OR REPLACE PACKAGE  pk_parctitpag IS 

procedure pkb_inc_parc( en_titpag_id  tit_pag.titpag_id%type 
                      , en_pedcomp_id ped_compra.pedcompra_id%type
                      , sv_sistema    out nocopy varchar2
                      , sv_processo   out nocopy varchar2
                      , sv_msg_erro   out nocopy varchar2
                      , sn_cd_erro    out nocopy number
                      );
                      
procedure pkb_altsit_titpag( en_titpag_id     in         tit_pag.titpag_id%type
                           , en_pedcompra_id  in         ped_compra.pedcompra_id%type
                           , sv_sistema       out nocopy varchar2
                           , sv_processo      out nocopy varchar2
                           , sv_msg_erro      out nocopy varchar2
                           , sn_cd_erro       out nocopy number
                           );

END pk_parctitpag;
/
