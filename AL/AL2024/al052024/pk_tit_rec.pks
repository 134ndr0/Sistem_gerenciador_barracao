create or replace package pk_tit_rec is

procedure pkb_incvenda ( en_venda_id venda.venda_id%type 
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       );
procedure pkb_incfrete ( en_fretes_id fretes.fretes_id%type 
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       );

procedure pkb_infopag_parctitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 );
procedure pkb_infopag_visttitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
                                 , en_fretes_id     in             fretes.fretes_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 );
                                     
end pk_tit_rec;
/
