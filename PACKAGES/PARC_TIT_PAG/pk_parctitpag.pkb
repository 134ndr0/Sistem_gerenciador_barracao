CREATE OR REPLACE PACKAGE BODY            "PK_PARCTITPAG" IS

procedure pkb_inc_parc( en_titpag_id   tit_pag.titpag_id%type
                      , en_pedcomp_id  ped_compra.pedcompra_id%type
                      , sv_sistema     out nocopy varchar2
                      , sv_processo    out nocopy varchar2
                      , sv_msg_erro    out nocopy varchar2
                      , sn_cd_erro     out nocopy number
                      ) is

   vn_vlrttl      tit_pag.vlr_ttl%type;
   vn_sit_tit     tit_pag.sit%type;
   vn_pedcomp_id  tit_pag.pedcompra_id%type;
   vd_priparc     ped_compra.pri_parc%type;
   vn_periodparc  ped_compra.period_parc%type;
   vn_qtdeparc    ped_compra.qtde_parc%type;
   vn_tppag       ped_compra.tp_pag%type;
   vn_vlrparc     parc_tit_pag.vlr%type;
   vn_qtde_exist  number;
   vd_dtvenc      date;
   ve_validacao   exception;

BEGIN

   savepoint sp_inc_parc;

   -- Trava o título: dois cliques seguidos não geram as parcelas duas vezes.
   select tp.vlr_ttl
        , tp.sit
        , tp.pedcompra_id
        , pc.pri_parc
        , pc.period_parc
        , pc.qtde_parc
        , pc.tp_pag
     into vn_vlrttl
        , vn_sit_tit
        , vn_pedcomp_id
        , vd_priparc
        , vn_periodparc
        , vn_qtdeparc
        , vn_tppag
     from tit_pag     tp
        , ped_compra  pc
    where pc.pedcompra_id = tp.pedcompra_id
      and tp.titpag_id    = en_titpag_id
      for update of tp.sit;

   if en_pedcomp_id is not null and en_pedcomp_id <> vn_pedcomp_id then
      sv_msg_erro := 'O título '||en_titpag_id||' não pertence ao pedido '||en_pedcomp_id||'. Verifique!';
      raise ve_validacao;
   end if;

   if vn_sit_tit = 4 then --CANCELADO
      sv_msg_erro := 'O título '||en_titpag_id||' está cancelado. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_tppag, 0 ) <> 1 then --PARCELADO
      sv_msg_erro := 'O pedido '||vn_pedcomp_id||' não é parcelado. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_vlrttl, 0 ) <= 0 then
      sv_msg_erro := 'O título '||en_titpag_id||' está com valor zerado. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_qtdeparc, 0 ) < 1 or vd_priparc is null then
      sv_msg_erro := 'Informe no pedido a quantidade de parcelas e a data da primeira parcela. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_periodparc, -1 ) not in ( 0, 1, 2 ) then --MENSAL, QUINZENAL, SEMANAL
      sv_msg_erro := 'Periodicidade '||nvl( pk_coorp_padutil.fkg_dominio( 'PED_COMPRA.PERIOD_PARC', vn_periodparc ), '(vazia)' )
                   ||' não gera parcelas automaticamente. Verifique!';
      raise ve_validacao;
   end if;

   select count(*)
     into vn_qtde_exist
     from parc_tit_pag  pt
    where pt.titpag_id = en_titpag_id;

   if vn_qtde_exist > 0 then
      sv_msg_erro := 'As parcelas do título '||en_titpag_id||' já foram geradas. Verifique!';
      raise ve_validacao;
   end if;

   -- Valor da parcela arredondado para baixo; a diferença dos centavos vai na última.
   vn_vlrparc := trunc( vn_vlrttl / vn_qtdeparc, 2 );

   for vn_parc in 1 .. vn_qtdeparc loop

      vd_dtvenc := case vn_periodparc
                      when 0 then add_months( vd_priparc, vn_parc - 1 )   --MENSAL
                      when 1 then vd_priparc + ( 15 * ( vn_parc - 1 ) )   --QUINZENAL
                      when 2 then vd_priparc + ( 7  * ( vn_parc - 1 ) )   --SEMANAL
                   end;

      insert into parc_tit_pag ( dt_venc
                               , dt_cad
                               , vlr
                               , titpag_id
                               )
                        values ( vd_dtvenc
                               , sysdate
                               , case when vn_parc = vn_qtdeparc
                                      then vn_vlrttl - ( vn_vlrparc * ( vn_qtdeparc - 1 ) )
                                      else vn_vlrparc
                                 end
                               , en_titpag_id
                               );

   end loop;

EXCEPTION
   when ve_validacao then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITPAG.PKB_INC_PARC';
      sn_cd_erro  := 20000;
   when no_data_found then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITPAG.PKB_INC_PARC';
      sv_msg_erro := 'Título '||en_titpag_id||' de pedido de compra não encontrado. Verifique!';
      sn_cd_erro  := 20000;
   when others then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITPAG.PKB_INC_PARC';
      sv_msg_erro := substr( 'Erro ao gerar as parcelas: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_inc_parc;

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
