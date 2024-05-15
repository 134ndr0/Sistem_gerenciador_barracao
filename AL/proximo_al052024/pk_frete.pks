CREATE OR REPLACE PACKAGE pk_frete IS

procedure pkb_printfrete( en_fretes_id in         fretes.fretes_id%type
                        , sv_sistema    out nocopy varchar2
                        , sv_processo   out nocopy varchar2
                        , sv_msg_erro   out nocopy varchar2
                        , sn_cd_erro    out nocopy number
                        );

procedure pkb_html_analfretes( en_dt_inic              date
                             , en_dt_fim               date
                             , en_clie_id              clie.clie_id%type
                             , sv_sistema   out nocopy varchar2
                             , sv_processo  out nocopy varchar2
                             , sv_msg_erro  out nocopy varchar2
                             , sn_cd_erro   out nocopy number
                             );
                        
procedure pkb_canc( en_fretes_id  in         fretes.fretes_id%type
                  , sv_sistema    out nocopy varchar2
                  , sv_processo   out nocopy varchar2
                  , sv_msg_erro   out nocopy varchar2
                  , sn_cd_erro    out nocopy number
                  );
END pk_frete;
/
