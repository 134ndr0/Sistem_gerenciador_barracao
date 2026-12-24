CREATE OR REPLACE PACKAGE pk_titpag IS

type t_tab_titpag is table of tit_pag%rowtype index by binary_integer;

procedure pkb_inc ( est_titpag in out nocopy  t_tab_titpag
                  , sv_sistema    out nocopy  varchar2
                  , sv_processo   out nocopy  varchar2
                  , sv_msg_erro   out nocopy  varchar2
                  , sn_cd_erro    out nocopy  number
                  );

procedure pkb_infopag_parctitpag ( en_titpag_id     in             tit_pag.titpag_id%type
                                 , en_pedcompra_id  in             ped_compra.pedcompra_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 );
                                 
procedure pkb_alt_sit( en_titpag_id in   tit_pag.titpag_id%type
                     , en_sit       in   tit_pag.sit%type
                     , sv_sistema   out  varchar2
                     , sv_processo  out  varchar2
                     , sv_msg_erro  out  varchar2
                     , sn_cd_erro   out  number
                     );
        
END pk_titpag;
/
