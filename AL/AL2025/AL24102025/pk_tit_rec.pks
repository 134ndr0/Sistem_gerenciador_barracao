CREATE OR REPLACE PACKAGE pk_tit_rec IS

  -- Author  : LEANDRO
  -- Created : 09/07/2024 11:03:35

function fkg_qtdefrete( en_fretes_id in fretes.fretes_id%type ) return number;
                      
function fkg_vlrttl_frete( en_clie_id  in clie.clie_id%type
                         , ed_dt_inic  in date
                         , ed_dt_fim   in date 
                         ) return number;


function fkg_qtdevend ( ed_dt_inic   in date
                      , ed_dt_fim    in date 
                      ) return number;
                      
function fkg_vlrttl_venda( en_clie_id  in clie.clie_id%type
                         , ed_dt_inic  in date
                         , ed_dt_fim   in date 
                         ) return number;
                         
procedure pkb_incfrete ( en_fretes_id fretes.fretes_id%type 
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       );

procedure pkb_infopag_visttitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
                                 , en_fretes_id     in             fretes.fretes_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 );

procedure pkb_infopag_parctitrec ( en_titrec_id     in             tit_rec.titrec_id%type
                                 , en_venda_id      in             venda.venda_id%type
                                 , sv_sistema       out nocopy     varchar2
                                 , sv_processo      out nocopy     varchar2
                                 , sv_msg_erro      out nocopy     varchar2
                                 , sn_cd_erro       out nocopy     number
                                 );
procedure pkb_incvenda ( en_venda_id  in   venda.venda_id%type
                       , sv_sistema   out  varchar2
                       , sv_processo  out  varchar2  
                       , sv_msg_erro  out  varchar2  
                       , sn_cd_erro   out  number
                       );

END pk_tit_rec;
/
