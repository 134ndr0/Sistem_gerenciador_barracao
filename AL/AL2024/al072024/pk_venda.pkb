CREATE OR REPLACE PACKAGE BODY pk_venda IS

function fkg_qtde_venda( en_dt_inic   in  date 
                       , en_dt_fim    in  date 
                       , en_clie_id   in  clie.clie_id%type
                       , en_sit_venda in  venda.sit%type
                       ) return number is
 
  vn_qtde_venda  number(10); 
  
  vv_erro_local varchar(1000);   

  vv_sistema  varchar2(200);
  vv_processo varchar2(200);
  vv_msg_erro varchar2(200);
  vn_cd_erro  number(10);    
                
BEGIN
   select count(ve.venda_id)
     into vn_qtde_venda
     from venda   ve
        , clie    cl
    where ve.clie_id  = en_clie_id
      and ve.clie_id  = cl.clie_id
      and cl.sit      = 1 --ativo
      and ve.sit      = decode(en_sit_venda, null, ve.sit, en_sit_venda)
      and ve.dt_venda  between en_dt_inic and en_dt_fim;
   
   return (vn_qtde_venda);

EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      vv_sistema    := 'SGB-FRUTAS';
      vv_processo   := 'PK_VENDA.PKB_INC';
      vv_msg_erro   := sqlerrm;
      if vn_cd_erro is null then
         vn_cd_erro := 99999;
      end if;
      
      vv_erro_local := 'Sistema.: '||vv_sistema||' Erro.: '||vv_msg_erro||' Processo.: '||vv_processo||' Código.: '||vn_cd_erro;
      
      return (vv_erro_local);


END fkg_qtde_venda;

function fkg_qtde_prodvend_clie ( en_dt_inic    in date
                                , en_dt_fim     in date
                                , en_clie_id    in clie.clie_id%type
                                , en_produto_id in produto.produto_id%type
                                , en_embala_id  in embala.embala_id%type
                                ) return number is 
  vn_qtde_prodvend number(10); 
  
  vv_erro_local varchar(1000);   

  vv_sistema  varchar2(200);
  vv_processo varchar2(200);
  vv_msg_erro varchar2(200);
  vn_cd_erro  number(10);    
                
BEGIN
   select sum(iv.qtde) 
     into vn_qtde_prodvend
     from venda      ve
        , item_venda iv 
    where ve.venda_id   = iv.venda_id
      and iv.embala_id  = en_embala_id
      and iv.produto_id = en_produto_id
      and ve.clie_id    = en_clie_id
      and ve.sit        = 1 --concluída
      and ve.dt_venda between en_dt_inic and en_dt_fim;
      
    return (vn_qtde_prodvend);  
EXCEPTION
   when no_data_found then 
      return(0);
      
   when others then 
      vv_sistema    := 'SGB-FRUTAS';
      vv_processo   := 'PK_VENDA.PKB_INC';
      vv_msg_erro   := sqlerrm;
      if vn_cd_erro is null then
         vn_cd_erro := 99999;
      end if;
      
      vv_erro_local := 'Sistema.: '||vv_sistema||' Erro.: '||vv_msg_erro||' Processo.: '||vv_processo||' Código.: '||vn_cd_erro;
      
      return (vv_erro_local);


END fkg_qtde_prodvend_clie;


procedure pkb_inc ( est_venda      in out nocopy t_tab_venda
                  , sv_sistema        out nocopy varchar2
                  , sv_processo       out nocopy varchar2
                  , sv_msg_erro       out nocopy varchar2
                  , sn_cd_erro        out nocopy number
                  ) is 

                  
BEGIN
   for i in est_venda.first .. est_venda.last  
   loop
      begin
         insert into venda ( dt_venda
                           , dt_envio
                           , clie_id
                           , numero_venda
                           , ender_id
                           , obs
                           , tp_rec
                           , period_parc
                           , pri_parc
                           , qtde_parc
                           , sit
                           )
                    values ( est_venda(i).dt_venda
                           , est_venda(i).dt_envio
                           , est_venda(i).clie_id
                           , est_venda(i).numero_venda
                           , est_venda(i).ender_id
                           , est_venda(i).obs
                           , est_venda(i).tp_rec
                           , est_venda(i).period_parc
                           , est_venda(i).pri_parc
                           , est_venda(i).qtde_parc
                           , est_venda(i).sit
                           );
                           
      exception
         when others then 
            sn_cd_erro := 90000;
            raise;
      end;
   end loop;


EXCEPTION
   when others then 
      sv_sistema    := 'SGB-FRUTAS';
      sv_processo   := 'PK_VENDA.PKB_INC';
      sv_msg_erro   := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;
      
END pkb_inc;

procedure pkb_canc( en_venda_id  in   venda.venda_id%type 
                  , sv_sistema   out  varchar2
                  , sv_processo  out  varchar2
                  , sv_msg_erro  out  varchar2
                  , sn_cd_erro   out  number
                  ) IS
              
   vn_lixo        number(1);
   
   ve_erro_local  exception;
BEGIN
   select 1
     into vn_lixo 
     from venda    ve
        , tit_rec  tr
    where ve.venda_id  = tr.venda_id
      and tr.sit       in ( 1, 2) -- PAGO PARCIAL, PAGO
      and ve.venda_id  = en_venda_id;
      
   sv_msg_erro := 'Não é possível cancelar essa venda, pois já existe um título a receber em andamento. Podendo estar pago ou em atraso. Verifique!';
   sn_cd_erro  := 1;
   raise ve_erro_local;
      
EXCEPTION
   when no_data_found then 
      begin 
         update venda ve 
            set ve.sit = 3 --CANCELADO
          where ve.venda_id = en_venda_id;
         
         begin 
            select 1 
              into vn_lixo   
              from tit_rec  tr 
             where tr.venda_id = en_venda_id;
             
            begin
               update tit_rec  tr
                  set tr.sit = 4 --CANCELADO
                where tr.venda_id = en_venda_id;
            
            exception
               when others then 
                  if sn_cd_erro is null then 
                     sn_cd_erro := 90000;
                  end if;
                  raise;
                  
            end;
             
         exception
            when no_data_found then 
               null;
               
            when others then 
               if sn_cd_erro is null then 
                  sn_cd_erro := 90100;
               end if;
               raise;
         end;
         
      exception
         when others then 
            if sn_cd_erro is null then 
               sn_cd_erro := 90200;
            end if;
            raise;
      end;
   when ve_erro_local then 
      sv_sistema  := 'SGB';             
      sv_processo := 'PK_VENDA.PKB_CANC';
      
   when others then 
      sv_sistema  := 'SGB';             
      sv_processo := 'PK_VENDA.PKB_CANC';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then 
         sn_cd_erro := 99999;
      end if;
         

END pkb_canc;
      
END pk_venda;
/
