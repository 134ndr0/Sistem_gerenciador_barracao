CREATE OR REPLACE PACKAGE pk_tit_rec IS

  -- Author  : LEANDRO
  -- Created : 09/07/2024 11:03:35

function fkg_qtdevend ( en_venda_id in venda.venda_id%type
                      , en_clie_id  in clie.clie_id%type
                      , en_dt_inic  in date
                      , en_dt_fim   in date 
                      ) return number;
  
END pk_tit_rec;
/
