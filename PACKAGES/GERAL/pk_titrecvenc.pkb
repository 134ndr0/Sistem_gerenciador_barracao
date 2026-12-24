CREATE OR REPLACE PACKAGE BODY pk_titrecvenc IS

-- Aviso de contas a receber da página inicial (página 1 do APEX, região "AVISOS - CONTAS A RECEBER.").
--  - parcelas vencidas e não pagas (vencimento antes de hoje), de qualquer ano;
--  - parcelas que vencem de hoje até CONFIG_EMPR.DIAS_ALERTA_VENC_REC dias.
-- Títulos com parcela vencida passam para a situação EM ATRASO.
procedure pkb_html_titrecvenc ( sv_sistema   out nocopy varchar2
                              , sv_processo  out nocopy varchar2
                              , sv_msg_erro  out nocopy varchar2
                              , sn_cd_erro   out nocopy number
                              ) is

   vn_dias    config_empr.dias_alerta_venc_rec%type;
   vn_total   number := 0;
   vn_qtde    number := 0;

BEGIN

   select nvl( max( ce.dias_alerta_venc_rec ), 0 )
     into vn_dias
     from config_empr  ce;

   update /*+ disable_parallel_dml no_parallel(tr) */ -- serial: o Autonomous faria em paralelo e bloquearia a leitura de TIT_REC logo abaixo
          tit_rec  tr
      set tr.sit = 3 --em atraso
    where tr.sit not in ( 2, 3, 4 ) --diferente de pago, em atraso e cancelado
      and exists ( select 1
                     from parc_tit_rec  pt
                    where pt.titrec_id = tr.titrec_id
                      and pt.vlr_pg    is null
                      and pt.dt_venc   < trunc( sysdate ) );

   -- vencidas
   for reg in ( select tr.titrec_id
                     , pe.nome
                     , pt.dt_venc
                     , pt.vlr
                     , trunc( sysdate ) - pt.dt_venc                             dias_atraso
                     , pk_coorp_padutil.fkg_dominio( 'TITREC.SIT', tr.sit )      sit
                  from parc_tit_rec  pt
                     , tit_rec       tr
                     , venda         ve
                     , fretes        fr
                     , clie          cl
                     , pessoa        pe
                 where tr.titrec_id       = pt.titrec_id
                   and ve.venda_id    (+) = tr.venda_id
                   and fr.fretes_id   (+) = tr.fretes_id
                   and cl.clie_id         = nvl( ve.clie_id, fr.clie_id )
                   and pe.pessoa_id       = cl.pessoa_id
                   and tr.sit        not in ( 2, 4 ) --diferente de pago e cancelado
                   and pt.vlr_pg         is null
                   and pt.dt_venc         < trunc( sysdate )
                 order by pt.dt_venc
                        , tr.titrec_id )
   loop
      if vn_qtde = 0 then
         pk_html.pkb_alerta_ini( 'perigo', 'Títulos a receber atrasados' );
         pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Título', 'Cliente', 'Vencimento', 'Dias de atraso', 'Valor', 'Situação' )
                               , 'EECDDE' );
      end if;

      vn_qtde  := vn_qtde + 1;
      vn_total := vn_total + nvl( reg.vlr, 0 );

      pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg.titrec_id
                                                    , upper( reg.nome )
                                                    , pk_html.fkg_data( reg.dt_venc )
                                                    , reg.dias_atraso
                                                    , pk_html.fkg_vlr( reg.vlr )
                                                    , reg.sit ) );
   end loop;

   if vn_qtde > 0 then
      pk_html.pkb_tabela_fim;
      pk_html.pkb_alerta_total( 'Total atrasado', vn_total );
      pk_html.pkb_alerta_fim;
   else
      pk_html.pkb_alerta_ini( 'sucesso', 'Títulos a receber em dia!' );
      pk_html.pkb_alerta_fim;
   end if;

   -- próximas do vencimento
   vn_qtde  := 0;
   vn_total := 0;

   for reg in ( select tr.titrec_id
                     , pe.nome
                     , pt.dt_venc
                     , pt.vlr
                     , pt.dt_venc - trunc( sysdate )  dias
                  from parc_tit_rec  pt
                     , tit_rec       tr
                     , venda         ve
                     , fretes        fr
                     , clie          cl
                     , pessoa        pe
                 where tr.titrec_id       = pt.titrec_id
                   and ve.venda_id    (+) = tr.venda_id
                   and fr.fretes_id   (+) = tr.fretes_id
                   and cl.clie_id         = nvl( ve.clie_id, fr.clie_id )
                   and pe.pessoa_id       = cl.pessoa_id
                   and tr.sit        not in ( 2, 4 ) --diferente de pago e cancelado
                   and pt.vlr_pg         is null
                   and pt.dt_venc         >= trunc( sysdate )
                   and pt.dt_venc         <  trunc( sysdate ) + vn_dias + 1
                 order by pt.dt_venc
                        , tr.titrec_id )
   loop
      if vn_qtde = 0 then
         pk_html.pkb_alerta_ini( 'atencao', 'Títulos a receber que vencem nos próximos '||vn_dias||' dias' );
         pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Título', 'Cliente', 'Vencimento', 'Vence', 'Valor' )
                               , 'EECCD' );
      end if;

      vn_qtde  := vn_qtde + 1;
      vn_total := vn_total + nvl( reg.vlr, 0 );

      pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg.titrec_id
                                                    , upper( reg.nome )
                                                    , pk_html.fkg_data( reg.dt_venc )
                                                    , case reg.dias when 0 then 'hoje'
                                                                    when 1 then 'amanhã'
                                                                    else 'em '||reg.dias||' dias' end
                                                    , pk_html.fkg_vlr( reg.vlr ) ) );
   end loop;

   if vn_qtde > 0 then
      pk_html.pkb_tabela_fim;
      pk_html.pkb_alerta_total( 'Total a vencer', vn_total );
      pk_html.pkb_alerta_fim;
   end if;

EXCEPTION
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TITRECVENC.PKB_HTML_TITRECVENC';
      sv_msg_erro := substr( 'Erro ao montar o aviso de contas a receber: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_html_titrecvenc;

END pk_titrecvenc;
/
