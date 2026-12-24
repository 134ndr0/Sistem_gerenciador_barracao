CREATE OR REPLACE package body          pk_relaccompvend_lucro is

procedure pkb_retornalucro ( en_venda_id       venda.venda_id%type
                           , en_pedcompra_id   ped_compra.pedcompra_id%type
                           , sv_sistema        out nocopy  varchar2
                           , sv_processo       out nocopy  varchar2
                           , sv_msg_erro       out nocopy  varchar2
                           , sn_cd_erro        out nocopy  number
                           ) is

   vn_totalvend      number;
   vn_totalcomp      number;


BEGIN
   begin
        -- soma total valor da vinda e da compra
      select sum(iv.vlr * iv.qtde) total_itemv
           , sum(ipc.vlr_unit * ipc.qtde) total_itemc
        into vn_totalvend
           , vn_totalcomp
        from item_venda        iv
           , item_ped_compra   ipc
           , venda             ve
           , ped_compra        pc
       where iv.venda_id      =  ve.venda_id
         and pc.pedcompra_id  =  ipc.pedcompra_id
         and ve.venda_id      =  en_venda_id
         and pc.pedcompra_id  =  en_pedcompra_id;



      exception

        when no_data_found then

           raise_application_error(-2000,'PK_RELACCOMPVENDA_LUCRO.PKB_RETORNALUCRO / ERRO..:' || sqlerrm);

        when too_many_rows then

           raise_application_error(-2100,'PK_RELACCOMPVENDA_LUCRO.PKB_RETORNALUCRO / ERRO..:' || sqlerrm);

        when others then

           sn_cd_erro := 90000;

           if sn_cd_erro is null then
              raise;
           end if;

   end;


EXCEPTION
  when others then

     sv_sistema  := 'CA-FRUTAS';
     sv_processo := 'PK_RELACCOMPVEND_LUCRO.PKB_RETORNALUCRO';
     sv_msg_erro := 'ERRO NA PACKAGE / ERRO:' ||sqlerrm;

     if sn_cd_erro is null then
        sn_cd_erro := '99999';
     end if;

END pkb_retornalucro;



end pk_relaccompvend_lucro;
/
