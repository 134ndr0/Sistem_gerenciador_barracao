CREATE OR REPLACE PACKAGE pk_pedcompra IS 

procedure pkb_canc ( en_pedcompra_id   ped_compra.pedcompra_id%type
                   , sv_sistema   out nocopy varchar2
                   , sv_processo  out nocopy varchar2
                   , sv_msg_erro  out nocopy varchar2
                   , sn_cd_erro   out nocopy number
                   );
                   
END pk_pedcompra;
/
