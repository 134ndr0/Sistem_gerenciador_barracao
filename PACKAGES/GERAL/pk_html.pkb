CREATE OR REPLACE PACKAGE BODY pk_html IS

-- Dados da empresa que não estão em tabela (a razão social vem de EMPR_CLIE).
-- Para mudar telefone, cidade ou PIX dos documentos, altere só aqui.
cv_nome_fant   constant varchar2(60)  := 'Beto Ferreira';
cv_cidade      constant varchar2(60)  := 'Aguaí-SP';
cv_fones       constant varchar2(100) := 'Vivo (11) 97354-5855 · Claro (19) 99238-3730';
cv_pix_chave   constant varchar2(60)  := '422.111.858-00';
cv_pix_nome    constant varchar2(60)  := 'Taynah Pigolli Ferreira';
cv_pix_banco   constant varchar2(60)  := 'Sicoob';

-- alinhamento das colunas da tabela aberta em pkb_tabela_ini (E esquerda, D direita, C centro)
gv_alinha      varchar2(100);

-- true entre pkb_alerta_ini e pkb_alerta_fim: tabelas usam as classes do tema do APEX
gb_tela        boolean := false;

function fkg_esc( ev_texto  in  varchar2 ) return varchar2 is
BEGIN
   return apex_escape.html( ev_texto );
END fkg_esc;


function fkg_vlr( en_vlr  in  number ) return varchar2 is
BEGIN

   if en_vlr is null then
      return ( null );
   end if;

   return ( 'R$ '||to_char( en_vlr, 'fm999G999G990D00', 'nls_numeric_characters='',.''' ) );

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_HTML.FKG_VLR. Erro.: '||sqlerrm );
END fkg_vlr;


function fkg_qtde( en_qtde  in  number ) return varchar2 is
BEGIN

   if en_qtde = trunc( en_qtde ) then
      return ( to_char( en_qtde, 'fm999G999G990', 'nls_numeric_characters='',.''' ) );
   end if;

   return ( to_char( en_qtde, 'fm999G999G990D00', 'nls_numeric_characters='',.''' ) );

EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_HTML.FKG_QTDE. Erro.: '||sqlerrm );
END fkg_qtde;


function fkg_data( ed_data  in  date ) return varchar2 is
BEGIN
   return ( to_char( ed_data, 'dd/mm/yyyy' ) );
END fkg_data;


function fkg_nome_empr return varchar2 is

   vv_nome  empr_clie.nome_empr%type;

BEGIN

   select ec.nome_empr
     into vv_nome
     from config_empr  ce
        , empr_clie    ec
    where ec.emprclie_id = ce.emprclie_id
      and rownum         = 1;

   return ( vv_nome );

EXCEPTION
   when no_data_found then
      return ( null );
   when others then
      raise_application_error( -20000, 'PK_HTML.FKG_NOME_EMPR. Erro.: '||sqlerrm );
END fkg_nome_empr;


function fkg_doc_pessoa( en_pessoa_id  in  pessoa.pessoa_id%type ) return varchar2 is

   vv_doc  varchar2(30);

BEGIN

   begin
      select pk_coorp_padutil.fkg_mask_cpf( pf.cpf )
        into vv_doc
        from pf  pf
       where pf.pessoa_id = en_pessoa_id
         and rownum       = 1;
   exception
      when no_data_found then
         select regexp_replace( lpad( pj.cnpj_raiz, 8, '0' ), '^(\d{2})(\d{3})(\d{3})$', '\1.\2.\3' )||'/'||lpad( pj.cnpj_filial, 4, '0' )||'-'||lpad( pj.cnpj_dv, 2, '0' )
           into vv_doc
           from pj  pj
          where pj.pessoa_id = en_pessoa_id
            and rownum       = 1;
   end;

   return ( vv_doc );

EXCEPTION
   when no_data_found then
      return ( null );
   when others then
      raise_application_error( -20000, 'PK_HTML.FKG_DOC_PESSOA. Erro.: '||sqlerrm );
END fkg_doc_pessoa;


procedure pkb_doc_ini is
BEGIN

   gb_tela := false;

   htp.p('<style>
.imp-doc{font-family:Arial,Helvetica,sans-serif;color:#222;max-width:960px;margin:0 auto;font-size:14px;line-height:1.35}
.imp-via{background:#fff;border:1px solid #d0d0d0;border-radius:6px;padding:18px 22px;margin-bottom:18px;break-inside:avoid;page-break-inside:avoid}
.imp-cab{display:flex;justify-content:space-between;align-items:flex-start;gap:16px;border-bottom:2px solid #222;padding-bottom:10px;margin-bottom:14px}
.imp-empresa{font-size:18px;font-weight:bold;text-transform:uppercase}
.imp-empresa-info{font-size:12px;color:#555;margin-top:3px}
.imp-doc-tit{text-align:right;white-space:nowrap;margin-left:auto}
.imp-doc-tit b{display:block;font-size:13px;text-transform:uppercase;letter-spacing:.05em;color:#555}
.imp-doc-tit span{display:block;font-size:22px;font-weight:bold}
.imp-doc-tit small{display:block;font-size:11px;color:#777}
.imp-campos{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px 18px;margin-bottom:14px}
.imp-campo.l2{grid-column:span 2}.imp-campo.l3{grid-column:span 3}.imp-campo.l4{grid-column:span 4}
.imp-rot{font-size:10px;color:#666;text-transform:uppercase;letter-spacing:.05em}
.imp-val{font-size:14px;font-weight:bold;overflow-wrap:anywhere}
.imp-rolagem{overflow-x:auto}
.imp-tab{width:100%;border-collapse:collapse;margin:4px 0 14px}
.imp-tab th{font-size:10px;color:#555;text-transform:uppercase;letter-spacing:.05em;text-align:left;border-bottom:1.5px solid #222;padding:5px 6px}
.imp-tab td{font-size:13px;padding:6px;border-bottom:1px solid #e4e4e4;vertical-align:top}
.imp-tab tbody tr:nth-child(even) td{background:#f6f6f6}
.imp-tab .d{text-align:right;white-space:nowrap}.imp-tab .c{text-align:center;white-space:nowrap}
.imp-totais{display:flex;justify-content:flex-end;flex-wrap:wrap;gap:10px;margin-bottom:14px}
.imp-total{border:1px solid #cfcfcf;border-radius:4px;padding:6px 14px;text-align:right;min-width:150px}
.imp-total.dest{border:2px solid #222}
.imp-total.dest .imp-val{font-size:19px}
.imp-cab.imp-cab-box{border:2px solid #222;border-radius:4px;padding:8px 16px;align-items:center}
.imp-cab-box .imp-contato{flex:1;border:0;padding:0;margin:0}
.imp-cab-box .imp-doc-tit{border-left:1px solid #999;padding-left:16px}
.imp-contato{border:2px solid #222;border-radius:4px;padding:8px 12px;margin-bottom:14px;text-align:center;font-weight:bold;font-size:17px;line-height:1.5;text-transform:uppercase}
.imp-pix{border:1px dashed #999;border-radius:4px;padding:8px 12px;font-size:13px;margin-bottom:14px}
.imp-obs{font-size:13px;margin-bottom:14px}
.imp-aviso{border:1px solid #e0b000;background:#fff8e1;border-radius:4px;padding:12px 14px;margin-bottom:14px}
.imp-ass{display:flex;justify-content:flex-end;margin-top:40px}
.imp-ass div{width:55%;border-top:1px solid #222;padding-top:4px;text-align:center;font-size:12px;color:#444}
@media (max-width:640px){.imp-campos{grid-template-columns:repeat(2,minmax(0,1fr))}.imp-campo.l3,.imp-campo.l4{grid-column:span 2}.imp-cab{flex-direction:column}.imp-doc-tit{text-align:left}}
@media print{
 html,body{background:#fff!important}
 *:has(.imp-doc){overflow:visible!important;height:auto!important;max-height:none!important;min-height:0!important;position:static!important;transform:none!important;margin:0!important;padding:0!important;border:0!important;box-shadow:none!important;background:#fff!important}
 body *:not(.imp-doc):not(.imp-doc *):not(:has(.imp-doc)){display:none!important}
 .imp-doc{width:100%;max-width:none;font-size:15px;-webkit-print-color-adjust:exact;print-color-adjust:exact}
 .imp-via{border:0;border-radius:0;padding:0 0 4mm;margin:0;box-sizing:border-box}
 .imp-via:first-child:nth-last-child(2){min-height:50vh}
 .imp-via+.imp-via{border-top:1px dashed #888;padding-top:5mm}
 .imp-empresa{font-size:20px}.imp-empresa-info{font-size:13px}
 .imp-doc-tit b{font-size:14px}.imp-doc-tit span{font-size:22px}.imp-doc-tit small{font-size:12px}
 .imp-rot{font-size:11px}.imp-val{font-size:16px}
 .imp-tab th{font-size:11px}.imp-tab td{font-size:15px;padding:4px 6px}
 .imp-total.dest .imp-val{font-size:20px}
 .imp-pix,.imp-obs{font-size:14px}
 .imp-contato{font-size:19px}
 .imp-ass{margin-top:28px}.imp-ass div{font-size:13px}
}
</style>');

   htp.p('<div class="imp-doc">');

END pkb_doc_ini;


procedure pkb_doc_fim is
BEGIN
   htp.p('</div>');
END pkb_doc_fim;


procedure pkb_via_ini( ev_titulo   in  varchar2
                     , ev_numero   in  varchar2
                     , ev_via      in  varchar2  default null
                     , eb_simples  in  boolean   default false
                     ) is
BEGIN

   htp.p('<section class="imp-via">');
   htp.p('<header class="imp-cab'||case when eb_simples then ' imp-cab-box' end||'">');

   if eb_simples then
      pkb_contato;
   else
      htp.p('<div><div class="imp-empresa">'||fkg_esc( fkg_nome_empr )||'</div>'
          ||'<div class="imp-empresa-info">'||fkg_esc( cv_nome_fant||' · '||cv_cidade||' · '||cv_fones )||'</div></div>');
   end if;

   htp.p('<div class="imp-doc-tit"><b>'||fkg_esc( ev_titulo )||'</b>'
       ||'<span>Nº '||fkg_esc( ev_numero )||'</span>'
       ||'<small>'||case when eb_simples then to_char( sysdate, 'dd/mm/yyyy' )
                         else 'Emitido em '||to_char( sysdate, 'dd/mm/yyyy hh24:mi' ) end||'</small>'
       ||case when ev_via is not null then '<small>'||fkg_esc( ev_via )||'</small>' end
       ||'</div>');
   htp.p('</header>');

END pkb_via_ini;


procedure pkb_via_fim is
BEGIN
   htp.p('</section>');
END pkb_via_fim;


procedure pkb_campos_ini is
BEGIN
   htp.p('<div class="imp-campos">');
END pkb_campos_ini;


procedure pkb_campo( ev_rotulo   in  varchar2
                   , ev_valor    in  varchar2
                   , en_largura  in  number    default 1
                   ) is
BEGIN

   htp.p('<div class="imp-campo'||case when en_largura between 2 and 4 then ' l'||en_largura end||'">'
       ||'<div class="imp-rot">'||fkg_esc( ev_rotulo )||'</div>'
       ||'<div class="imp-val">'||nvl( fkg_esc( ev_valor ), '-' )||'</div></div>');

END pkb_campo;


procedure pkb_campos_fim is
BEGIN
   htp.p('</div>');
END pkb_campos_fim;


function fkg_classe_col( en_col   in  number
                       , ev_base  in  varchar2
                       ) return varchar2 is

   vv_classe  varchar2(100);

BEGIN

   vv_classe := trim( ev_base||' '||case upper( substr( gv_alinha, en_col, 1 ) )
                                       when 'D' then case when gb_tela then 'u-tR' else 'd' end
                                       when 'C' then case when gb_tela then 'u-tC' else 'c' end
                                    end );

   return ( case when vv_classe is not null then ' class="'||vv_classe||'"' end );

END fkg_classe_col;


procedure pkb_tabela_ini( et_colunas  in  t_tab_celula
                        , ev_alinha   in  varchar2  default null
                        ) is
BEGIN

   gv_alinha := ev_alinha;

   if gb_tela then
      htp.p('<div class="t-Report t-Report--altRowsDefault t-Report--stretch"><div class="t-Report-wrap"><div class="t-Report-tableWrap">'
          ||'<table class="t-Report-report"><thead><tr>');
   else
      htp.p('<div class="imp-rolagem"><table class="imp-tab"><thead><tr>');
   end if;

   for i in 1 .. et_colunas.count loop
      htp.p('<th'||fkg_classe_col( i, case when gb_tela then 't-Report-colHead' end )||'>'||fkg_esc( et_colunas(i) )||'</th>');
   end loop;
   htp.p('</tr></thead><tbody>');

END pkb_tabela_ini;


procedure pkb_tabela_linha( et_celulas  in  t_tab_celula ) is

   vv_linha  varchar2(32767) := '<tr>';

BEGIN

   for i in 1 .. et_celulas.count loop
      vv_linha := vv_linha||'<td'||fkg_classe_col( i, case when gb_tela then 't-Report-cell' end )||'>'||fkg_esc( et_celulas(i) )||'</td>';
   end loop;
   htp.p( vv_linha||'</tr>' );

END pkb_tabela_linha;


procedure pkb_tabela_fim is
BEGIN

   if gb_tela then
      htp.p('</tbody></table></div></div></div>');
   else
      htp.p('</tbody></table></div>');
   end if;
   gv_alinha := null;

END pkb_tabela_fim;


procedure pkb_alerta_ini( ev_tipo    in  varchar2
                        , ev_titulo  in  varchar2
                        ) is
BEGIN

   gb_tela := true;

   htp.p('<div class="t-Alert t-Alert--horizontal t-Alert--defaultIcons t-Alert--'
       ||case lower( ev_tipo ) when 'sucesso' then 'success'
                               when 'atencao' then 'warning'
                               when 'perigo'  then 'danger'
                               else 'info'
         end
       ||'" role="alert"><div class="t-Alert-wrap"><div class="t-Alert-icon"><span class="t-Icon"></span></div>'
       ||'<div class="t-Alert-content"><div class="t-Alert-header"><h2 class="t-Alert-title">'||fkg_esc( ev_titulo )||'</h2></div>'
       ||'<div class="t-Alert-body">');

END pkb_alerta_ini;


procedure pkb_alerta_total( ev_rotulo  in  varchar2
                          , en_valor   in  number
                          ) is
BEGIN
   htp.p('<div class="u-tR"><strong>'||fkg_esc( ev_rotulo )||': '||fkg_vlr( nvl( en_valor, 0 ) )||'</strong></div>');
END pkb_alerta_total;


procedure pkb_alerta_fim is
BEGIN
   htp.p('</div></div><div class="t-Alert-buttons"></div></div></div>');
   gb_tela := false;
END pkb_alerta_fim;


procedure pkb_totais_ini is
BEGIN
   htp.p('<div class="imp-totais">');
END pkb_totais_ini;


procedure pkb_total( ev_rotulo    in  varchar2
                   , en_valor     in  number
                   , eb_destaque  in  boolean  default false
                   ) is
BEGIN

   htp.p('<div class="imp-total'||case when eb_destaque then ' dest' end||'">'
       ||'<div class="imp-rot">'||fkg_esc( ev_rotulo )||'</div>'
       ||'<div class="imp-val">'||fkg_vlr( nvl( en_valor, 0 ) )||'</div></div>');

END pkb_total;


procedure pkb_totais_fim is
BEGIN
   htp.p('</div>');
END pkb_totais_fim;


procedure pkb_pix is
BEGIN

   htp.p('<div class="imp-pix"><span class="fa fa-qrcode" aria-hidden="true"></span> <strong>PIX</strong> &nbsp; '
       ||'Chave: <strong>'||fkg_esc( cv_pix_chave )||'</strong> &nbsp;·&nbsp; '
       ||'Favorecido: '||fkg_esc( cv_pix_nome )||' &nbsp;·&nbsp; '
       ||'Banco: '||fkg_esc( cv_pix_banco )||'</div>');

END pkb_pix;


procedure pkb_contato is
BEGIN

   htp.p('<div class="imp-contato">'
       ||'<div>'||fkg_esc( cv_nome_fant||' / '||cv_cidade )||'</div>'
       ||'<div>Chave PIX: '||fkg_esc( cv_pix_chave )||' / '||fkg_esc( cv_pix_nome )||'</div>'
       ||'<div>'||fkg_esc( replace( cv_fones, ' · ', ' / ' ) )||'</div>'
       ||'</div>');

END pkb_contato;


procedure pkb_obs( ev_obs  in  varchar2 ) is
BEGIN

   if trim( ev_obs ) is not null then
      htp.p('<div class="imp-obs"><span class="imp-rot">Observação</span><br>'||fkg_esc( ev_obs )||'</div>');
   end if;

END pkb_obs;


procedure pkb_assinatura( ev_rotulo  in  varchar2 ) is
BEGIN
   htp.p('<div class="imp-ass"><div>'||fkg_esc( ev_rotulo )||'</div></div>');
END pkb_assinatura;


procedure pkb_aviso( ev_msg  in  varchar2 ) is
BEGIN
   htp.p('<div class="imp-aviso"><span class="fa fa-info-circle" aria-hidden="true"></span> '||fkg_esc( ev_msg )||'</div>');
END pkb_aviso;


procedure pkb_erro( ev_sistema   in  varchar2
                  , ev_processo  in  varchar2
                  , ev_msg_erro  in  varchar2
                  , en_cd_erro   in  number
                  ) is
BEGIN

   htp.p('<div style="font-family:Arial,Helvetica,sans-serif;border:1px solid #c62828;background:#fdecea;color:#7f1d1d;border-radius:4px;padding:12px 16px;margin:12px 0">'
       ||'<strong><span class="fa fa-exclamation-triangle" aria-hidden="true"></span> Não foi possível montar o documento.</strong><br>'
       ||fkg_esc( ev_msg_erro )
       ||'<div style="font-size:11px;margin-top:6px">'||fkg_esc( ev_sistema||' · '||ev_processo||' · Cód. '||en_cd_erro )||'</div></div>');

END pkb_erro;

END pk_html;
/
