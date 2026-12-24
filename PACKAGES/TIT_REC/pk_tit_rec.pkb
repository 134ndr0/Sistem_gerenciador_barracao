CREATE OR REPLACE PACKAGE BODY            "PK_TIT_REC" IS

function fkg_qtdefrete( en_fretes_id in fretes.fretes_id%type ) return number is

   vn_qtde_frete    number(15,2);
BEGIN
   select sum(tr.vlr_ttl) qtde_rec
     into vn_qtde_frete
     from tit_rec tr
    where tr.fretes_id = en_fretes_id
      and tr.sit       = 2; --PAGO

   return ( vn_qtde_frete );

EXCEPTION
   when no_data_found then
      return(0);

   when others then
      raise_application_error( -20000, 'Erro.: '||sqlerrm||' Processo.: PK_TIT_REC.FKG_QTDEFRETE');

END fkg_qtdefrete;

function fkg_vlrttl_frete( en_clie_id   in clie.clie_id%type
                         , ed_dt_inic   in date
                         , ed_dt_fim    in date
                         ) return number IS

   vn_vlr_ttl  number(10,2);
BEGIN
   select distinct sum(tr.vlr_ttl)
     into vn_vlr_ttl
     from tit_rec  tr
        , fretes   fr
    where tr.fretes_id  = fr.fretes_id
      and fr.sit        = 1 --CONCLUÍDO
      and tr.sit        = 2 --PAGO
      and fr.clie_id    = en_clie_id
      and tr.dt_incl  >= trunc(ed_dt_inic)
      and tr.dt_incl  <  trunc(ed_dt_fim) + 1; -- até o fim do último dia (dt_incl tem hora)

   return( vn_vlr_ttl );
EXCEPTION
   when no_data_found then
      return( 0 );

   when others then
      raise_application_error( -20000, ' PK_TIT_REC.FKG_VLRTTL_FRETE. Erro.: '||sqlerrm);

END fkg_vlrttl_frete;


function fkg_qtdevend ( ed_dt_inic    in date
                      , ed_dt_fim     in date
                      ) return number is

   vn_qtde_vend    number(10,2);
BEGIN
   select sum(tr.vlr_ttl) qtde_rec
     into vn_qtde_vend
     from tit_rec tr
    where tr.sit       = 2 --pago
      and exists( select 1
                    from venda ve
                   where tr.venda_id = ve.venda_id
                     and ve.sit      = 1 ) --CONCLUÍDO
      and tr.dt_incl  >= trunc(ed_dt_inic)
      and tr.dt_incl  <  trunc(ed_dt_fim) + 1; -- até o fim do último dia (dt_incl tem hora)


   return ( vn_qtde_vend );

EXCEPTION
   when no_data_found then
      return(0);

   when others then
      raise_application_error( -20000, 'Erro.: '||sqlerrm||' Processo.: PK_TIT_REC.FKG_QTDEVEND');

END fkg_qtdevend;

function fkg_vlrrec_frete( ed_dt_inic  in date
                         , ed_dt_fim   in date
                         ) return number is

   vn_vlr_rec  number(15,2);
BEGIN
   select sum(tr.vlr_ttl)
     into vn_vlr_rec
     from tit_rec  tr
        , fretes   fr
    where tr.fretes_id  = fr.fretes_id
      and tr.sit        = 2 --PAGO
      and fr.sit        = 1 --CONCLUÍDO
      and tr.dt_incl   >= trunc(ed_dt_inic)
      and tr.dt_incl   <  trunc(ed_dt_fim) + 1; -- até o fim do último dia (dt_incl tem hora)

   return( nvl(vn_vlr_rec, 0) );

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_TIT_REC.FKG_VLRREC_FRETE. Erro.: '||sqlerrm );

END fkg_vlrrec_frete;

function fkg_vlrttl_venda( en_clie_id  in clie.clie_id%type
                         , ed_dt_inic   in date
                         , ed_dt_fim    in date
                         ) return number IS

   vn_vlr_ttl  number(10,2);
BEGIN
   select distinct sum(tr.vlr_ttl)
     into vn_vlr_ttl
     from tit_rec  tr
        , venda    ve
    where tr.venda_id  = ve.venda_id
      and ve.sit       = 1 --CONCLUÍDO
      and tr.sit       = 2 --PAGO
      and ve.clie_id   = en_clie_id
      and tr.dt_incl  >= trunc(ed_dt_inic)
      and tr.dt_incl  <  trunc(ed_dt_fim) + 1; -- até o fim do último dia (dt_incl tem hora)

   return( vn_vlr_ttl );
EXCEPTION
   when no_data_found then
      return( 0 );

   when others then
      raise_application_error( -20000, ' PK_TIT_REC.FKG_VLRTTL_VENDA. Erro.: '||sqlerrm);

END fkg_vlrttl_venda;

function fkg_tem_recebimento( en_titrec_id  in  tit_rec.titrec_id%type ) return boolean is

   vn_qtde  number;

BEGIN

   select count(*)
     into vn_qtde
     from dual
    where exists ( select 1
                     from vist_tit_rec  vt
                    where vt.titrec_id = en_titrec_id )
       or exists ( select 1
                     from parc_tit_rec  pt
                    where pt.titrec_id = en_titrec_id
                      and pt.vlr_pg    is not null );

   return ( vn_qtde > 0 );

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_TIT_REC.FKG_TEM_RECEBIMENTO. Erro.: '||sqlerrm );
END fkg_tem_recebimento;


procedure pkb_incfrete ( en_fretes_id fretes.fretes_id%type
                       , sv_sistema   out nocopy varchar2
                       , sv_processo  out nocopy varchar2
                       , sv_msg_erro  out nocopy varchar2
                       , sn_cd_erro   out nocopy number
                       ) is

   vn_sit_frete   fretes.sit%type;
   vn_vlrttl      tit_rec.vlr_ttl%type;
   vn_titrec_id   tit_rec.titrec_id%type;
   vn_vlr_tit     tit_rec.vlr_ttl%type;
   ve_validacao   exception;

BEGIN

   savepoint sp_inc_titrec;

   -- Trava o frete: dois cliques seguidos em Salvar não geram dois títulos.
   select fr.sit
     into vn_sit_frete
     from fretes  fr
    where fr.fretes_id = en_fretes_id
      for update;

   if vn_sit_frete = 2 then --CANCELADO
      sv_msg_erro := 'Frete '||en_fretes_id||' está cancelado e não gera título. Verifique!';
      raise ve_validacao;
   end if;

   select sum( it.qtde * it.vlr )
     into vn_vlrttl
     from item_frete  it
    where it.fretes_id = en_fretes_id;

   if nvl( vn_vlrttl, 0 ) <= 0 then
      sv_msg_erro := 'Frete '||en_fretes_id||' não tem itens ou o valor total está zerado. Verifique!';
      raise ve_validacao;
   end if;

   -- Título já existente (não cancelado) do frete.
   select min( tr.titrec_id )
     into vn_titrec_id
     from tit_rec  tr
    where tr.fretes_id = en_fretes_id
      and tr.sit      != 4; --diferente de cancelado

   if vn_titrec_id is null then

      insert into tit_rec ( fretes_id
                          , vlr_ttl
                          , dt_incl
                          , sit
                          )
                   values ( en_fretes_id
                          , vn_vlrttl
                          , sysdate
                          , 0 --PENDENTE
                          );

   else

      select tr.vlr_ttl
        into vn_vlr_tit
        from tit_rec  tr
       where tr.titrec_id = vn_titrec_id;

      -- Itens alterados depois do título: acerta o valor enquanto não houver recebimento.
      if vn_vlr_tit <> vn_vlrttl then

         if fkg_tem_recebimento( vn_titrec_id ) then
            sv_msg_erro := 'O título '||vn_titrec_id||' do frete '||en_fretes_id||' já tem recebimento e o valor dos itens mudou. Verifique!';
            raise ve_validacao;
         end if;

         update tit_rec  tr
            set tr.vlr_ttl   = vn_vlrttl
          where tr.titrec_id = vn_titrec_id;

      end if;

   end if;

   update fretes  fr
      set fr.sit       = 1 --CONCLUÍDO
    where fr.fretes_id = en_fretes_id
      and fr.sit       = 0; --EM ANDAMENTO

EXCEPTION
   when ve_validacao then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCFRETE';
      sn_cd_erro  := 20000;
   when no_data_found then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCFRETE';
      sv_msg_erro := 'Frete '||en_fretes_id||' não encontrado. Verifique!';
      sn_cd_erro  := 20000;
   when others then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCFRETE';
      sv_msg_erro := substr( 'Erro ao gerar o título do frete: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_incfrete;


procedure pkb_incvenda ( en_venda_id  in   venda.venda_id%type
                       , sv_sistema   out  varchar2
                       , sv_processo  out  varchar2
                       , sv_msg_erro  out  varchar2
                       , sn_cd_erro   out  number
                       ) IS

   vn_sit_venda   venda.sit%type;
   vn_vlrttl      tit_rec.vlr_ttl%type;
   vn_titrec_id   tit_rec.titrec_id%type;
   vn_vlr_tit     tit_rec.vlr_ttl%type;
   vn_qtde_parc   number;
   ve_validacao   exception;

BEGIN

   savepoint sp_inc_titrec;

   -- Trava a venda: dois cliques seguidos em Finalizar não geram dois títulos.
   select ve.sit
     into vn_sit_venda
     from venda  ve
    where ve.venda_id = en_venda_id
      for update;

   if vn_sit_venda = 3 then --CANCELADO
      sv_msg_erro := 'Venda '||en_venda_id||' está cancelada e não gera título. Verifique!';
      raise ve_validacao;
   end if;

   select sum( iv.qtde * iv.vlr )
     into vn_vlrttl
     from item_venda  iv
    where iv.venda_id = en_venda_id;

   if nvl( vn_vlrttl, 0 ) <= 0 then
      sv_msg_erro := 'Venda '||en_venda_id||' não tem itens ou o valor total está zerado. Verifique!';
      raise ve_validacao;
   end if;

   -- Título já existente (não cancelado) da venda.
   select min( tr.titrec_id )
     into vn_titrec_id
     from tit_rec  tr
    where tr.venda_id = en_venda_id
      and tr.sit     != 4; --diferente de cancelado

   if vn_titrec_id is null then

      insert into tit_rec ( venda_id
                          , vlr_ttl
                          , sit
                          , dt_incl
                          )
                   values ( en_venda_id
                          , vn_vlrttl
                          , 0 --PENDENTE
                          , sysdate
                          );

   else

      select tr.vlr_ttl
        into vn_vlr_tit
        from tit_rec  tr
       where tr.titrec_id = vn_titrec_id;

      -- Itens alterados depois do título: acerta o valor enquanto não houver recebimento nem parcelas.
      if vn_vlr_tit <> vn_vlrttl then

         select count(*)
           into vn_qtde_parc
           from parc_tit_rec  pt
          where pt.titrec_id = vn_titrec_id;

         if fkg_tem_recebimento( vn_titrec_id ) or vn_qtde_parc > 0 then
            sv_msg_erro := 'O título '||vn_titrec_id||' da venda '||en_venda_id||' já tem parcelas ou recebimento e o valor dos itens mudou. Verifique!';
            raise ve_validacao;
         end if;

         update tit_rec  tr
            set tr.vlr_ttl   = vn_vlrttl
          where tr.titrec_id = vn_titrec_id;

      end if;

   end if;

EXCEPTION
   when ve_validacao then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCVENDA';
      sn_cd_erro  := 20000;
   when no_data_found then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCVENDA';
      sv_msg_erro := 'Venda '||en_venda_id||' não encontrada. Verifique!';
      sn_cd_erro  := 20000;
   when others then
      rollback to sp_inc_titrec;
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_INCVENDA';
      sv_msg_erro := substr( 'Erro ao gerar o título da venda: '||sqlerrm, 1, 200 );
      sn_cd_erro  := 99999;
END pkb_incvenda;


procedure pkb_alt_sit( en_titrec_id  in   tit_rec.titrec_id%type
                     , en_sit        in   tit_rec.sit%type
                     , sv_sistema    out  varchar2
                     , sv_processo   out  varchar2
                     , sv_msg_erro   out  varchar2
                     , sn_cd_erro    out  number
                     ) IS

BEGIN
   update tit_rec tr
      set tr.sit       = en_sit
    where tr.titrec_id = en_titrec_id;

EXCEPTION
   when others then
      sv_processo := 'PK_TIT_REC.PKB_ALT_SIT';
      sv_sistema  := 'CA-FRUTAS';
      sv_msg_erro := sqlerrm;
      if sn_cd_erro is null then
         sn_cd_erro := 99999;
      end if;

END pkb_alt_sit;


-- Comprovante de recebimento do título a receber de venda ou de frete (página 46 do APEX).
-- Duas vias: cliente e barracão. À vista: VIST_TIT_REC; parcelado: PARC_TIT_REC.
procedure pkb_html_comprovante( en_titrec_id  in         tit_rec.titrec_id%type
                              , sv_sistema    out nocopy varchar2
                              , sv_processo   out nocopy varchar2
                              , sv_msg_erro   out nocopy varchar2
                              , sn_cd_erro    out nocopy number
                              ) is

   vn_pago     number;
   vn_qtde_pg  number;
   vb_achou    boolean := false;

BEGIN

   for reg in ( select tr.titrec_id
                     , tr.vlr_ttl
                     , tr.obs
                     , pk_coorp_padutil.fkg_dominio( 'TITREC.SIT', tr.sit ) sit
                     , case when tr.venda_id is not null then 'Venda nº '||ve.numero_venda
                            else 'Frete nº '||fr.fretes_id
                       end                                                   origem
                     , case when tr.venda_id is not null then ve.dt_venda
                            else fr.dt_incl
                       end                                                   dt_origem
                     , pe.pessoa_id
                     , pe.nome
                     , ( select count(*)
                           from parc_tit_rec  pt
                          where pt.titrec_id = tr.titrec_id ) qtde_parc
                  from tit_rec  tr
                     , venda    ve
                     , fretes   fr
                     , clie     cl
                     , pessoa   pe
                 where ve.venda_id   (+) = tr.venda_id
                   and fr.fretes_id  (+) = tr.fretes_id
                   and cl.clie_id        = nvl( ve.clie_id, fr.clie_id )
                   and pe.pessoa_id      = cl.pessoa_id
                   and tr.titrec_id      = en_titrec_id )
   loop
      vb_achou := true;

      select count(*)
        into vn_qtde_pg
        from ( select 1
                 from vist_tit_rec  vt
                where vt.titrec_id = en_titrec_id
               union all
               select 1
                 from parc_tit_rec  pt
                where pt.titrec_id = en_titrec_id
                  and pt.dt_pg     is not null );

      pk_html.pkb_doc_ini;

      if vn_qtde_pg = 0 then
         pk_html.pkb_aviso( 'O título '||reg.titrec_id||' ainda não tem recebimento registrado.' );
      else
         for vn_via in 1 .. 2 loop
            vn_pago := 0;

            pk_html.pkb_via_ini( ev_titulo => 'Comprovante de recebimento'
                                    , ev_numero => reg.titrec_id
                                    , ev_via    => case vn_via when 1 then '1ª via - cliente' else '2ª via - barracão' end );

            pk_html.pkb_campos_ini;
            pk_html.pkb_campo( 'Recebemos de',          upper( reg.nome ), 2 );
            pk_html.pkb_campo( 'CPF / CNPJ',            pk_html.fkg_doc_pessoa( reg.pessoa_id ) );
            pk_html.pkb_campo( 'Situação do título',    reg.sit );
            pk_html.pkb_campo( 'Referente a',           reg.origem );
            pk_html.pkb_campo( 'Data',                  pk_html.fkg_data( reg.dt_origem ) );
            pk_html.pkb_campo( 'Forma de recebimento',  case when reg.qtde_parc > 0 then 'Parcelado em '||reg.qtde_parc||'x'
                                                                  else 'À vista' end, 2 );
            pk_html.pkb_campos_fim;

            if reg.qtde_parc = 0 then
               pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Data do recebimento', 'Valor recebido', 'Observação' ), 'CDE' );

               for reg1 in ( select vt.dt_pag
                                  , vt.vlr
                                  , vt.obs
                               from vist_tit_rec  vt
                              where vt.titrec_id = en_titrec_id
                              order by vt.dt_pag
                                     , vt.visttitrec_id )
               loop
                  vn_pago := vn_pago + nvl( reg1.vlr, 0 );
                  pk_html.pkb_tabela_linha( pk_html.t_tab_celula( pk_html.fkg_data( reg1.dt_pag )
                                                                          , pk_html.fkg_vlr( reg1.vlr )
                                                                          , reg1.obs ) );
               end loop;
            else
               pk_html.pkb_tabela_ini( pk_html.t_tab_celula( 'Parcela', 'Vencimento', 'Valor', 'Recebido em', 'Valor recebido', 'Observação' )
                                          , 'CCDCDE' );

               for reg1 in ( select row_number() over ( order by pt.dt_venc, pt.parctitrec_id ) nro
                                  , count(*)     over ()                                       qtde
                                  , pt.dt_venc
                                  , pt.vlr
                                  , pt.dt_pg
                                  , pt.vlr_pg
                                  , pt.obs
                               from parc_tit_rec  pt
                              where pt.titrec_id = en_titrec_id
                              order by pt.dt_venc
                                     , pt.parctitrec_id )
               loop
                  vn_pago := vn_pago + nvl( reg1.vlr_pg, 0 );
                  pk_html.pkb_tabela_linha( pk_html.t_tab_celula( reg1.nro||'/'||reg1.qtde
                                                                          , pk_html.fkg_data( reg1.dt_venc )
                                                                          , pk_html.fkg_vlr( reg1.vlr )
                                                                          , pk_html.fkg_data( reg1.dt_pg )
                                                                          , pk_html.fkg_vlr( reg1.vlr_pg )
                                                                          , reg1.obs ) );
               end loop;
            end if;

            pk_html.pkb_tabela_fim;

            pk_html.pkb_totais_ini;
            pk_html.pkb_total( 'Valor do título', reg.vlr_ttl );
            pk_html.pkb_total( 'Total recebido',  vn_pago, eb_destaque => true );
            pk_html.pkb_totais_fim;

            pk_html.pkb_obs( reg.obs );
            pk_html.pkb_assinatura( 'Recebido por' );

            pk_html.pkb_via_fim;
         end loop;
      end if;

      pk_html.pkb_doc_fim;
   end loop;

   if not vb_achou then
      raise no_data_found;
   end if;

EXCEPTION
   when no_data_found then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_HTML_COMPROVANTE';
      sv_msg_erro := 'Título a receber não encontrado. Verifique!';
      sn_cd_erro  := 20000;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
   when others then
      sv_sistema  := 'CA-FRUTAS';
      sv_processo := 'PK_TIT_REC.PKB_HTML_COMPROVANTE';
      sv_msg_erro := 'Erro ao montar o comprovante de recebimento: '||sqlerrm;
      sn_cd_erro  := 99999;
      pk_html.pkb_erro( sv_sistema, sv_processo, sv_msg_erro, sn_cd_erro );
END pkb_html_comprovante;

END pk_tit_rec;
/
