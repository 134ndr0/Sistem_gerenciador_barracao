CREATE OR REPLACE PACKAGE pk_frete IS

function fkg_qtde_frete ( en_dt_inic   in  date 
                        , en_dt_fim    in  date 
                        , en_clie_id   in  clie.clie_id%type
                        , en_sit_frete in  fretes.sit%type
                        ) return number;

procedure pkb_printfrete( en_fretes_id in         fretes.fretes_id%type
                        , sv_sistema    out nocopy varchar2
                        , sv_processo   out nocopy varchar2
                        , sv_msg_erro   out nocopy varchar2
                        , sn_cd_erro    out nocopy number
                        );
                        
procedure pkb_canc( en_fretes_id  in         fretes.fretes_id%type
                  , sv_sistema    out nocopy varchar2
                  , sv_processo   out nocopy varchar2
                  , sv_msg_erro   out nocopy varchar2
                  , sn_cd_erro    out nocopy number
                  );
END pk_frete;
/
