CREATE OR REPLACE package          pk_relaccompvend_lucro is

  -- Author  : MOCHO 02
  -- Created : 15/08/2023 15:16:09
  -- Purpose :

procedure pkb_retornalucro ( en_venda_id       venda.venda_id%type
                           , en_pedcompra_id   ped_compra.pedcompra_id%type
                           , sv_sistema        out nocopy  varchar2
                           , sv_processo       out nocopy  varchar2
                           , sv_msg_erro       out nocopy  varchar2
                           , sn_cd_erro        out nocopy  number
                           );

end pk_relaccompvend_lucro;
/
