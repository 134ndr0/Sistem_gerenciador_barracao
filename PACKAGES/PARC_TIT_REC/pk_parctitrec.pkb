CREATE OR REPLACE PACKAGE BODY            "PK_PARCTITREC" IS

procedure pkb_inc_parc( en_titrec_id  tit_rec.titrec_id%type
                      , en_titvenda_id venda.venda_id%type
                      , sv_sistema    out nocopy varchar2
                      , sv_processo   out nocopy varchar2
                      , sv_msg_erro   out nocopy varchar2
                      , sn_cd_erro    out nocopy number
                      ) is

   vn_vlrttl      tit_rec.vlr_ttl%type;
   vn_sit_tit     tit_rec.sit%type;
   vn_venda_id    tit_rec.venda_id%type;
   vd_priparc     venda.pri_parc%type;
   vn_periodparc  venda.period_parc%type;
   vn_qtdeparc    venda.qtde_parc%type;
   vn_tprec       venda.tp_rec%type;
   vn_vlrparc     parc_tit_rec.vlr%type;
   vn_qtde_exist  number;
   vd_dtvenc      date;
   ve_validacao   exception;

BEGIN

   savepoint sp_inc_parc;

   -- Trava o título: dois cliques seguidos não geram as parcelas duas vezes.
   select tr.vlr_ttl
        , tr.sit
        , tr.venda_id
        , ve.pri_parc
        , ve.period_parc
        , ve.qtde_parc
        , ve.tp_rec
     into vn_vlrttl
        , vn_sit_tit
        , vn_venda_id
        , vd_priparc
        , vn_periodparc
        , vn_qtdeparc
        , vn_tprec
     from tit_rec  tr
        , venda    ve
    where ve.venda_id  = tr.venda_id
      and tr.titrec_id = en_titrec_id
      for update of tr.sit;

   if en_titvenda_id is not null and en_titvenda_id <> vn_venda_id then
      sv_msg_erro := 'O título '||en_titrec_id||' não pertence à venda '||en_titvenda_id||'. Verifique!';
      raise ve_validacao;
   end if;

   if vn_sit_tit = 4 then --CANCELADO
      sv_msg_erro := 'O título '||en_titrec_id||' está cancelado. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_tprec, 0 ) <> 1 then --PARCELADO
      sv_msg_erro := 'A venda '||vn_venda_id||' não é parcelada. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_vlrttl, 0 ) <= 0 then
      sv_msg_erro := 'O título '||en_titrec_id||' está com valor zerado. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_qtdeparc, 0 ) < 1 or vd_priparc is null then
      sv_msg_erro := 'Informe na venda a quantidade de parcelas e a data da primeira parcela. Verifique!';
      raise ve_validacao;
   end if;

   if nvl( vn_periodparc, 0 ) not in ( 1, 2, 3 ) then --SEMANAL, QUINZENAL, MENSAL
      sv_msg_erro := 'Periodicidade '||nvl( pk_coorp_padutil.fkg_dominio( 'VENDA_PERIODPARC.SIT', vn_periodparc ), '(vazia)' )
                   ||' não gera parcelas automaticamente. Verifique!';
      raise ve_validacao;
   end if;

   select count(*)
     into vn_qtde_exist
     from parc_tit_rec  pt
    where pt.titrec_id = en_titrec_id;

   if vn_qtde_exist > 0 then
      sv_msg_erro := 'As parcelas do título '||en_titrec_id||' já foram geradas. Verifique!';
      raise ve_validacao;
   end if;

   -- Valor da parcela arredondado para baixo; a diferença dos centavos vai na última.
   vn_vlrparc := trunc( vn_vlrttl / vn_qtdeparc, 2 );

   for vn_parc in 1 .. vn_qtdeparc loop

      vd_dtvenc := case vn_periodparc
                      when 1 then vd_priparc + ( 7  * ( vn_parc - 1 ) )   --SEMANAL
                      when 2 then vd_priparc + ( 15 * ( vn_parc - 1 ) )   --QUINZENAL
                      when 3 then add_months( vd_priparc, vn_parc - 1 )   --MENSAL
                   end;

      insert into parc_tit_rec ( parctitrec_id
                               , dt_venc
                               , dt_cad
                               , vlr
                               , titrec_id
                               )
                        values ( parctitrec_seq.nextval
                               , vd_dtvenc
                               , sysdate
                               , case when vn_parc = vn_qtdeparc
                                      then vn_vlrttl - ( vn_vlrparc * ( vn_qtdeparc - 1 ) )
                                      else vn_vlrparc
                                 end
                               , en_titrec_id
                               );

   end loop;

EXCEPTION
   when ve_validacao then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITREC.PKB_INC_PARC';
      sn_cd_erro  := 20000;
   when no_data_found then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITREC.PKB_INC_PARC';
      sv_msg_erro := 'Título '||en_titrec_id||' de venda não encontrado. Verifique!';
      sn_cd_erro  := 20000;
   when others then
      rollback to sp_inc_parc;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_PARCTITREC.PKB_INC_PARC';
      sv_msg_erro := substr( 'Erro ao gerar as parcelas: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_inc_parc;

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
