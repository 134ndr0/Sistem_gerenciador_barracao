CREATE OR REPLACE PACKAGE BODY pk_parctitrec IS

procedure pkb_inc_parc( en_titrec_id  tit_rec.titrec_id%type 
                      , en_titvenda_id venda.venda_id%type
                      , sv_sistema    out nocopy varchar2
                      , sv_processo   out nocopy varchar2
                      , sv_msg_erro   out nocopy varchar2
                      , sn_cd_erro    out nocopy number
                      ) is 
   
   
   vn_vlrtll      tit_rec.vlr_ttl%type;
   vd_priparc     venda.pri_parc%type;
   vn_periodparc  venda.period_parc%type;           
   vn_vlrparc     parc_tit_rec.vlr%type;
   vn_qtdeparc    venda.qtde_parc%type;
   vn_tprec       venda.tp_rec%type;
   vd_dtparc      date;
   vd_dtatual     date; 
   vd_somadt      date;
     
  
                  
BEGIN
                  
   select ve.pri_parc
        , sum(iv.qtde * iv.vlr) vlr_ttl
        , ve.period_parc
        , ve.qtde_parc
        , ve.tp_rec
     into vd_priparc
        , vn_vlrtll
        , vn_periodparc
        , vn_qtdeparc
        , vn_tprec
     from tit_rec      tr
        , venda        ve
        , item_venda   iv
    where tr.venda_id = ve.venda_id
      and ve.venda_id = iv.venda_id
      and tr.venda_id = en_titvenda_id
      and tr.sit     != 4 --Diferente de cancelado.
      group by ve.pri_parc, ve.period_parc, ve.qtde_parc, ve.tp_rec;
      
    
      --- vlr parcela
      vn_vlrparc := vn_vlrtll / vn_qtdeparc;
      
      --- recebe data p/ primeira parcela 
      vd_dtparc  := vd_priparc;
      
      --- recebe data atual;
      vd_dtatual := sysdate;
      
      
      if en_titrec_id is not null then --- se parâmetro não estiver nulo 
          
         if vn_tprec = 1 and vn_periodparc = 1 then  -- se o título for parcelado e semanal
           
            for reg in 1..vn_qtdeparc
               
               loop
                  begin
                     
                     insert into parc_tit_rec ( parctitrec_id
                                              , dt_venc
                                              , dt_cad
                                              , vlr
                                              , titrec_id)
                                        values( parctitrec_seq.nextval
                                              , vd_dtparc
                                              , vd_dtatual
                                              , vn_vlrparc
                                              , en_titrec_id); 
                     
                     vd_somadt := vd_dtparc + 7;
                     vd_dtparc := vd_somadt;
                                                            
                  end;                         
               end loop;
         end if;
         
         if vn_tprec = 1 and vn_periodparc = 2 then  -- se o título for parcelado e quinzenal
              
               for reg1 in 1..vn_qtdeparc
                  
                  loop
                     begin
                        
                        insert into parc_tit_rec ( parctitrec_id
                                                 , dt_venc
                                                 , dt_cad
                                                 , vlr
                                                 , titrec_id)
                                           values( parctitrec_seq.nextval
                                                 , vd_dtparc
                                                 , vd_dtatual
                                                 , vn_vlrparc
                                                 , en_titrec_id); 
                        
                        vd_somadt := vd_dtparc + 15;
                        vd_dtparc := vd_somadt;
                                                               
                     end;                         
                  end loop;
         end if;
         
         if vn_tprec = 1 and vn_periodparc = 3 then  -- se o título for parcelado e Mensal
              
               for reg2 in 1..vn_qtdeparc
                  
                  loop
                     begin
                        
                        insert into parc_tit_rec ( parctitrec_id
                                                 , dt_venc
                                                 , dt_cad
                                                 , vlr
                                                 , titrec_id)
                                           values( parctitrec_seq.nextval
                                                 , vd_dtparc
                                                 , vd_dtatual
                                                 , vn_vlrparc
                                                 , en_titrec_id); 
                        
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

procedure pkb_altsit_titrec( en_titrec_id     in         tit_rec.titrec_id%type
                           , en_venda_id      in         venda.venda_id%type
                           , sv_sistema       out nocopy varchar2
                           , sv_processo      out nocopy varchar2
                           , sv_msg_erro      out nocopy varchar2
                           , sn_cd_erro       out nocopy number
                           ) is
   
   vd_dtatual date;
   
BEGIN
   
   vd_dtatual := sysdate;

   for reg in( select count(pt.vlr_pg) qtde_pg
                    , ve.qtde_parc
                 from parc_tit_rec   pt 
                    , tit_rec        tr
                    , venda          ve
                where tr.titrec_id     = pt.titrec_id
                  and tr.titrec_id     = en_titrec_id
                  and tr.venda_id      = ve.venda_id
                  and tr.venda_id      = en_venda_id
                  and tr.titrec_id     != 4 -- diferente de cancelado
                  group by ve.qtde_parc)
   loop
      begin          

         if reg.qtde_pg is not null and reg.qtde_pg > 0  then ---verifica se a variável não está nula e é maior que z. 
   
            update tit_rec set sit = 1 where tit_rec.titrec_id = en_titrec_id; --- atualiza o campo sit para 1 PAGO PARCIAL 
            
         end if;              
      
      
         if reg.qtde_pg = reg.qtde_parc then 
         
 
             update tit_rec set sit = 2 where tit_rec.titrec_id = en_titrec_id; -- PAGO 
         
         end if;
         
            
               
         exception
            when no_data_found then 
            
            sv_msg_erro := 'Nenhuma linha com valor pago, encontrada: '|| sqlerrm; 
            sn_cd_erro  := '90000';
            raise;
                        
      end;
   end loop;
   
   begin 
   
      vd_dtatual := sysdate;
      for reg1 in(select pt.dt_venc
                       , pt.vlr_pg
                    from parc_tit_rec   pt
                       , tit_rec        tr
                       , venda          ve
                   where pt.titrec_id  =   tr.titrec_id
                     and tr.venda_id   =   ve.venda_id
                     and pt.titrec_id  =   en_titrec_id
                     and tr.venda_id   =   en_venda_id
                     and pt.dt_venc   <=   vd_dtatual
                     and tr.sit       !=   4 --diferente de cancelado.
                     and pt.vlr_pg     is  null)
         
      loop
         begin  
          
            if reg1.vlr_pg is null then   
            
               if reg1.dt_venc <= vd_dtatual then 
              
                  update tit_rec tr 
                     set sit = 3  -- EM ATRASO 
                   where tr.titrec_id = en_titrec_id 
                     and tr.venda_id  = en_venda_id;
                   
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
       sv_processo := 'PK_PARCTITREC.PKB_ALTSIT_TITREC';
       if sv_msg_erro is null then
          sv_msg_erro := 'Dados não encontrados';
       end if;
       if sn_cd_erro is null then 
          sn_cd_erro := 99000;
       end if; 
              
    when others then 
       sv_sistema  := 'CA-FRUTAS';  
       sv_processo := 'PK_PARCTITREC.PKB_ALTSIT_TITREC';
       sv_msg_erro := 'Erro desconhecido: '|| sqlerrm; 
       if sn_cd_erro is null then
          sn_cd_erro  := 99999;
       end if;
      

end pkb_altsit_titrec;
   
END pk_parctitrec;
/
