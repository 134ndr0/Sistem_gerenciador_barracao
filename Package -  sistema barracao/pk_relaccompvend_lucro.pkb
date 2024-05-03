create or replace package body pk_relaccompvend_lucro is

procedure pkb_retornalucro ( en_venda_id       in  venda.venda_id%type
                           , en_pedcompra_id   in  ped_compra.pedcompra_id%type
                           , sv_sistema        out nocopy  varchar2
                           , sv_processo       out nocopy  varchar2
                           , sv_msg_erro       out nocopy  varchar2
                           , sn_cd_erro        out nocopy  number
                           ) is
   
BEGIN
   
   htp.p('<br>');          
   htp.p('<div class="card bg-light">');
      htp.p('<div class="row">');
         htp.p('<div class="col"> <strong> Total Compra:  </strong> </div>');
         htp.p('<div class="col"> <strong> Total Venda:  </strong> </div>');
      htp.p('</div>');
      
      
   
   if en_pedcompra_id is not null then
    
      
      for reg in(select sum(iv.vlr * iv.qtde)       total_itemv
                      , ipc.qtde * ipc.vlr_unit     total_itemc
                   from item_venda        iv
                      , item_ped_compra   ipc
                      , venda             ve
                      , ped_compra        pc
                  where iv.venda_id      =  ve.venda_id
                    and pc.pedcompra_id  =  ipc.pedcompra_id
                    and ve.venda_id      =  en_venda_id
                    and pc.pedcompra_id  =  en_pedcompra_id
                    group by ipc.qtde, ipc.vlr_unit)
   
      loop
         begin
            
             htp.p('<div class="row">');
                htp.p('<div class="col">' || to_char(reg.total_itemc, 'fml999G999G990D00') || ' </div>'); 
                htp.p('<div class="col">' || to_char(reg.total_itemv, 'fml999G999G990D00') || ' </div>'); 
             htp.p('</div>');
            
         end;   
      end loop;
   
   htp.p('</div>');
   
   end if;       
     
EXCEPTION

   when others then
    
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_RELACCOMPVEND_LUCRO.PKB_RETORNALUCRO'; 
      sv_msg_erro := 'ERRO DESCONHECIDO. ERRO: '|| sqlerrm;
      sn_cd_erro  := '99999';
 
  

    
      

end pkb_retornalucro;



     
end pk_relaccompvend_lucro;
/
