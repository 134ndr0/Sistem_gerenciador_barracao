CREATE OR REPLACE PACKAGE BODY pk_parctitpag IS

procedure pkb_inc_parc( en_titpag_id   tit_pag.titpag_id%type 
                      , en_pedcomp_id  ped_compra.pedcompra_id%type
                      , sv_sistema     out nocopy varchar2
                      , sv_processo    out nocopy varchar2
                      , sv_msg_erro    out nocopy varchar2
                      , sn_cd_erro     out nocopy number
                      ) is 
   
   
   vn_vlrtll      tit_pag.vlr_ttl%type;
   vd_priparc     ped_compra.pri_parc%type;
   vn_periodparc  ped_compra.period_parc%type;           
   vn_vlrparc     parc_tit_pag.vlr%type;
   vn_qtdeparc    ped_compra.qtde_parc%type;
   vn_tppag       ped_compra.tp_pag%type;
   vd_dtparc      date;
   vd_dtatual     date; 
   vd_somadt      date;
     
  
                  
BEGIN
                  
   select pc.pri_parc
        , sum(ip.qtde * ip.vlr_unit) vlr_ttl
        , pc.period_parc
        , pc.qtde_parc
        , pc.tp_pag
     into vd_priparc
        , vn_vlrtll
        , vn_periodparc
        , vn_qtdeparc
        , vn_tppag
     from tit_pag          tp
        , ped_compra       pc
        , item_ped_compra  ip
    where tp.pedcompra_id = pc.pedcompra_id
      and pc.pedcompra_id = ip.pedcompra_id
      and tp.pedcompra_id = en_pedcomp_id
      group by pc.pri_parc, pc.period_parc, pc.qtde_parc, pc.tp_pag;
      
     DBMS_OUTPUT.PUT_LINE('TESTE1');
      --- vlr parcela
      vn_vlrparc := vn_vlrtll / vn_qtdeparc;
      
      --- recebe data p/ primeira parcela 
      vd_dtparc  := vd_priparc;
      
      --- recebe data atual;
      vd_dtatual := sysdate;
      
      
      if en_titpag_id is not null then --- se parâmetro não estiver nulo 
          
         if vn_tppag = 1 and vn_periodparc = 2 then  -- se o título for parcelado e semanal
       
            for reg in 1..vn_qtdeparc
               
               loop
                  begin
                     
                     insert into parc_tit_pag ( dt_venc
                                              , dt_cad
                                              , vlr
                                              , titpag_id
                                              )
                                        values( vd_dtparc
                                              , vd_dtatual
                                              , vn_vlrparc 
                                              , en_titpag_id); 
                     
                     vd_somadt := vd_dtparc + 7;
                     vd_dtparc := vd_somadt;
                                                            
                  end;                         
               end loop;
         end if;
         
         if vn_tppag = 1 and vn_periodparc = 1 then  -- se o título for parcelado e quinzenal
              
               for reg1 in 1..vn_qtdeparc
                  
                  loop
                     begin
                        
                     insert into parc_tit_pag ( dt_venc
                                              , dt_cad
                                              , vlr
                                              , titpag_id
                                              )
                                        values( vd_dtparc
                                              , vd_dtatual
                                              , vn_vlrparc 
                                              , en_titpag_id);
                        
                        vd_somadt := vd_dtparc + 15;
                        vd_dtparc := vd_somadt;
                                                               
                     end;                         
                  end loop;
         end if;

         if vn_tppag = 1 and vn_periodparc = 0 then  -- se o título for parcelado e Mensal
              
               for reg2 in 1..vn_qtdeparc
                  
                  loop
                     begin
                        
                     insert into parc_tit_pag ( dt_venc
                                              , dt_cad
                                              , vlr
                                              , titpag_id
                                              )
                                        values( vd_dtparc
                                              , vd_dtatual
                                              , vn_vlrparc 
                                              , en_titpag_id); 
                        
                        vd_somadt := vd_dtparc + 30;
                        vd_dtparc := vd_somadt;
                                                               
                     end;                         
                  end loop;
         end if;   
      end if;                                             


EXCEPTION 

   when others then 
      
       sv_sistema   := 'CA-FRUTAS';
       sv_processo  := 'PK_PARCTITREC.PKB_INC_PARC';
       sv_msg_erro  := 'ERRO NA PACKAGE: '||sqlerrm;
       sn_cd_erro   := '99999';
       
      
  
end pkb_inc_parc;

procedure pkb_altsit_titpag( en_titpag_id     in           tit_pag.titpag_id%type
                           , en_pedcompra_id  in           ped_compra.pedcompra_id%type
                           , sv_sistema       out nocopy varchar2
                           , sv_processo      out nocopy varchar2
                           , sv_msg_erro      out nocopy varchar2
                           , sn_cd_erro       out nocopy number
                           ) is
   
   vd_dtatual date;
   
BEGIN
   
   vd_dtatual := sysdate;

   for reg in( select count(pt.vlr_pag) qtde_pg
                    , pc.qtde_parc
                 from parc_tit_pag   pt 
                    , tit_pag        tr
                    , ped_compra     pc
                where tr.titpag_id      = pt.titpag_id
                  and tr.titpag_id      = en_titpag_id
                  and tr.pedcompra_id   = pc.pedcompra_id
                  and tr.pedcompra_id   = en_pedcompra_id
                  group by pc.qtde_parc)
   loop
      begin          
        
         if reg.qtde_pg is not null and reg.qtde_pg > 0 then ---verifica se a variável não está nula e se é maior que zero. 
            
            update tit_pag tp set sit = 1 where tp.titpag_id = en_titpag_id; --- atualiza o campo sit para 1 PAGO PARCIAL 
            
         end if;              
      
      
         if reg.qtde_pg = reg.qtde_parc then 
            
            update tit_pag tp set sit = 2 where tp.titpag_id = en_titpag_id; -- PAGO 
         
         end if;
            
               
         exception
            when others then  
            sn_cd_erro  := '90000';
            raise;
                        
      end;
   end loop;
   
   begin 
   
      vd_dtatual := sysdate;
      for reg1 in(select pt.dt_venc
                      , pt.vlr_pag
                   from parc_tit_pag   pt
                      , tit_pag        tr
                      , ped_compra     pc
                  where pt.titpag_id     =   tr.titpag_id
                    and tr.pedcompra_id  =   pc.pedcompra_id
                    and pt.titpag_id     =   en_titpag_id
                    and tr.pedcompra_id      =   en_pedcompra_id
                    and pt.dt_venc       <   vd_dtatual
                    and pt.vlr_pag        is  null)
         
      loop
         begin  
          
            if reg1.vlr_pag is null then   
            
               if reg1.dt_venc < vd_dtatual then 
              
                  update tit_pag tr 
                     set sit = 3  -- EM ATRASO 
                   where tr.titpag_id     = en_titpag_id 
                     and tr.pedcompra_id  = en_pedcompra_id;
                   
               end if;     
            end if;
         
            exception 
               when others  then
                  raise;  

         end;
      end loop;   
         
      exception
         when no_data_found then 
            sv_msg_erro := 'Nenhuma parcela com data de vencimento, encontrada: '|| sqlerrm; 
            sn_cd_erro  := '90200'; 
            raise;
         
         when others then 
            raise; 
   end;

EXCEPTION 

    when no_data_found then 
    
       sv_sistema  := 'CA-FRUTAS';  
       sv_processo := 'PK_PARCTITPAG.PKB_ALTSIT_TITPAG';
       sv_msg_erro := 'Nenhum valor encontrado.  '|| sqlerrm; 
       if sn_cd_erro is not null then 
          sn_cd_erro := 50000;
       end if; 
              
    when others then 
       sv_sistema  := 'CA-FRUTAS';  
       sv_processo := 'PK_PARCTITPAG.PKB_ALTSIT_TITPAG';
       sv_msg_erro := 'Erro desconhecido: '|| sqlerrm;
       if sn_cd_erro is null then 
          sn_cd_erro  := '99999';
       end if;
       
      

end pkb_altsit_titpag;

  
END pk_parctitpag;
/
