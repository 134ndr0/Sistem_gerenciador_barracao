create or replace package pk_parctitrec is

procedure pkb_inc_parc( en_titrec_id  tit_rec.titrec_id%type 
                      , en_titvenda_id venda.venda_id%type
                      , sv_sistema    out nocopy varchar2
                      , sv_processo   out nocopy varchar2
                      , sv_msg_erro   out nocopy varchar2
                      , sn_cd_erro    out nocopy number
                      );
                      
procedure pkb_altsit_titrec( en_titrec_id        in         tit_rec.titrec_id%type
                           , en_venda_id         in         venda.venda_id%type
                           , sv_sistema          out nocopy varchar2
                           , sv_processo         out nocopy varchar2
                           , sv_msg_erro         out nocopy varchar2
                           , sn_cd_erro          out nocopy number
                           );
                       

end pk_parctitrec;
/
