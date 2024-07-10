CREATE OR REPLACE PACKAGE BODY pk_tit_rec IS

function fkg_qtdevend ( en_venda_id in venda.venda_id%type
                      , en_clie_id  in clie.clie_id%type
                      , en_dt_inic  in date
                      , en_dt_fim   in date 
                      ) return number is
                       
   vn_qtde_venda    number(10);
BEGIN

   select sum(tr.vlr_ttl) qtde_rec
     into vn_qtde_venda
     from venda   ve 
        , tit_rec tr 
    where ve.venda_id = tr.venda_id
      and ve.clie_id  = en_clie_id--decode(en_clie_id, null, ve.clie_id, en_clie_id)
      and ve.venda_id = en_venda_id --decode(en_venda_id, null, ve.venda_id, en_venda_id)
      and ve.sit      = 1  -- venda concluída. 
      and tr.sit      = 2  -- título pago.
      and ve.dt_venda between en_dt_inic and en_dt_fim;
   
   return ( vn_qtde_venda );
   
EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      raise_application_error( -20000, 'Erro.: '||sqlerrm||' Processo.: PK_TIT_REC.FKG_QTDEVEND');

END fkg_qtdevend;

END pk_tit_rec;
/
