CREATE OR REPLACE package          pk_analis_venda is

  -- Author  : MOCHO 02
  -- Created : 08/08/2023 10:54:41
  -- Purpose :

 procedure pkb_prodmaisvend ( en_prodcat_id in number
                           , en_embala_id  in number
                           , en_dt_inic    in date
                           , en_dt_fin     in date);



end pk_analis_venda;
/
