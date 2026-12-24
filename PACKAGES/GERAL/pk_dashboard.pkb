CREATE OR REPLACE PACKAGE BODY pk_dashboard IS
--
-- ---------------------------------------------------------------------
-- Escreve um CLOB na página em pedaços (o htp aceita até 32767 bytes).
-- ---------------------------------------------------------------------
PROCEDURE pkb_htp_clob( ec_txt in clob ) IS
   vn_pos  pls_integer := 1;
   vn_tam  pls_integer := nvl( dbms_lob.getlength( ec_txt ), 0 );
BEGIN
   while vn_pos <= vn_tam loop
      htp.prn( dbms_lob.substr( ec_txt, 4000, vn_pos ) );
      vn_pos := vn_pos + 4000;
   end loop;
END pkb_htp_clob;
--
-- ---------------------------------------------------------------------
-- Dados do dashboard em JSON:
--   hoje, extraido, ultimoRecebimento
--   fat     : [{m: 'yyyy-mm', t: 'F'|'V', c: clie_id, v: valor}]  faturamento
--   rec     : {'yyyy-mm': valor}                                  recebido
--   aberto  : [{c: clie_id, t: 'F'|'V', v: valor, d: 'yyyy-mm-dd'}]  títulos a receber em aberto
--   clientes: {clie_id: nome}
-- O faturamento e o recebido começam em 1º de janeiro do ano passado,
-- para o gráfico de 12 meses e a comparação do ano com o anterior.
-- ---------------------------------------------------------------------
FUNCTION fkg_json_dados RETURN clob IS
   vd_ini  date := trunc( add_months( sysdate, -12 ), 'YYYY' );
   vc_fat  clob;
   vc_rec  clob;
   vc_abe  clob;
   vc_cli  clob;
   vv_ult  varchar2(10);
   vc_ret  clob;
BEGIN
   -- Faturamento por mês, tipo e cliente (soma dos itens, sem cancelados)
   select json_arrayagg( json_object( 'm' value x.mes, 't' value x.tipo, 'c' value x.clie_id, 'v' value x.vlr ) returning clob )
     into vc_fat
     from ( select to_char( trunc( y.dt, 'MM' ), 'yyyy-mm' ) mes
                 , y.tipo
                 , y.clie_id
                 , sum( y.vlr )                              vlr
              from ( select fr.dt_incl dt
                          , 'F'        tipo
                          , fr.clie_id
                          , ( select sum( itf.qtde * itf.vlr ) from item_frete itf where itf.fretes_id = fr.fretes_id ) vlr
                       from fretes fr
                      where fr.sit     <> 2 --cancelado
                        and fr.dt_incl >= vd_ini
                     union all
                     select ve.dt_venda
                          , 'V'
                          , ve.clie_id
                          , ( select sum( iv.qtde * iv.vlr ) from item_venda iv where iv.venda_id = ve.venda_id )
                       from venda ve
                      where ve.sit      <> 3 --cancelada
                        and ve.dt_venda >= vd_ini ) y
             where y.vlr is not null
             group by trunc( y.dt, 'MM' ), y.tipo, y.clie_id ) x;
   --
   -- Recebido por mês, pela data do pagamento (à vista e parcelas)
   select json_objectagg( key x.mes value x.vlr returning clob )
     into vc_rec
     from ( select to_char( trunc( y.dt, 'MM' ), 'yyyy-mm' ) mes
                 , sum( y.vlr )                              vlr
              from ( select vt.dt_pag dt
                          , vt.vlr
                       from vist_tit_rec vt
                      where vt.dt_pag >= vd_ini
                     union all
                     select pt.dt_pg
                          , pt.vlr_pg
                       from parc_tit_rec pt
                      where pt.vlr_pg is not null
                        and pt.dt_pg  >= vd_ini ) y
             group by trunc( y.dt, 'MM' ) ) x;
   --
   -- Títulos a receber em aberto: saldo e data de referência
   -- (parcela mais antiga não paga, ou a data do título quando é à vista)
   select json_arrayagg( json_object( 'c' value x.clie_id, 't' value x.tipo, 'v' value x.vlr, 'd' value x.dt_ref ) returning clob )
     into vc_abe
     from ( select nvl( ve.clie_id, fr.clie_id )   clie_id
                 , nvl2( tr.venda_id, 'V', 'F' )   tipo
                 , tr.vlr_ttl
                   - nvl( ( select sum( vt.vlr )    from vist_tit_rec vt where vt.titrec_id = tr.titrec_id ), 0 )
                   - nvl( ( select sum( pt.vlr_pg ) from parc_tit_rec pt where pt.titrec_id = tr.titrec_id ), 0 ) vlr
                 , to_char( nvl( ( select min( pt.dt_venc )
                                     from parc_tit_rec pt
                                    where pt.titrec_id = tr.titrec_id
                                      and pt.vlr_pg    is null )
                               , trunc( tr.dt_incl ) ), 'yyyy-mm-dd' ) dt_ref
              from tit_rec tr
                 , venda   ve
                 , fretes  fr
             where tr.sit           in ( 0, 1, 3 ) --pendente, pago parcial, em atraso
               and ve.venda_id  (+) = tr.venda_id
               and fr.fretes_id (+) = tr.fretes_id ) x
    where x.vlr > 0;
   --
   -- Nomes dos clientes que aparecem nos dados acima
   select json_objectagg( key to_char( cl.clie_id ) value pe.nome returning clob )
     into vc_cli
     from clie   cl
        , pessoa pe
    where pe.pessoa_id = cl.pessoa_id
      and (    exists ( select 1 from fretes fr where fr.clie_id = cl.clie_id and fr.dt_incl  >= vd_ini )
            or exists ( select 1 from venda  ve where ve.clie_id = cl.clie_id and ve.dt_venda >= vd_ini )
            or exists ( select 1
                          from tit_rec tr
                             , fretes  fr
                         where fr.fretes_id = tr.fretes_id
                           and fr.clie_id   = cl.clie_id
                           and tr.sit       in ( 0, 1, 3 ) ) --em aberto
            or exists ( select 1
                          from tit_rec tr
                             , venda   ve
                         where ve.venda_id = tr.venda_id
                           and ve.clie_id  = cl.clie_id
                           and tr.sit      in ( 0, 1, 3 ) ) ); --em aberto
   --
   -- Último recebimento lançado
   select to_char( max( x.dt ), 'yyyy-mm-dd' )
     into vv_ult
     from ( select max( vt.dt_pag ) dt from vist_tit_rec vt
            union all
            select max( pt.dt_pg )     from parc_tit_rec pt ) x;
   --
   vc_ret := '{"hoje":"'      || to_char( sysdate, 'yyyy-mm-dd' )       || '"'
          || ',"extraido":"'  || to_char( sysdate, 'dd/mm/yyyy hh24:mi' ) || '"'
          || ',"ultimoRecebimento":' || case when vv_ult is null then 'null' else '"' || vv_ult || '"' end
          || ',"fat":';
   vc_ret := vc_ret || nvl( vc_fat, to_clob( '[]' ) ) || ',"rec":'      || nvl( vc_rec, to_clob( '{}' ) )
                    || ',"aberto":'   || nvl( vc_abe, to_clob( '[]' ) )
                    || ',"clientes":' || nvl( vc_cli, to_clob( '{}' ) ) || '}';
   --
   -- Impede que um nome com "</" feche o <script> da página
   return replace( vc_ret, '</', '<\/' );
   --
EXCEPTION
   when others then
      raise_application_error( -20000, 'PK_DASHBOARD.FKG_JSON_DADOS. Erro.: ' || sqlerrm );
END fkg_json_dados;
--
-- ---------------------------------------------------------------------
-- Estilo: tudo dentro de .dsb para não mexer no restante da página.
-- ---------------------------------------------------------------------
PROCEDURE pkb_css IS
BEGIN
   htp.p( q'~<style>
.dsb{--surface:#fff;--ink:#191919;--ink2:#666;--grid:#e7e7e7;--axis:#c2c2c2;--ring:rgba(11,11,11,.12);
  --s1:#257de0;--s2:#f47230;--muted:#c9c9c9;--fade:.28;--good:#006c10;--crit:#dc3c3d;
  --warnbg:#fff6e0;--warnink:#6b4a00;--warnring:#f2c66d;
  --o1:#84b9f3;--o2:#519ced;--o3:#257de0;--o4:#1b64be;--o5:#0f4a96;--o6:#0e3d7e;
  color:var(--ink);font-size:14px;line-height:1.4;max-width:1200px;margin:0 auto}
.dsb,.dsb *{box-sizing:border-box}
.dsb .dsb-top{display:flex;flex-wrap:wrap;gap:12px;align-items:flex-end;justify-content:space-between;margin-bottom:14px}
.dsb .dsb-tit{font-size:22px;font-weight:700;margin:0}
.dsb .dsb-sub{color:var(--ink2);font-size:13px;margin-top:3px}
.dsb .dsb-chips{display:flex;gap:6px;flex-wrap:wrap}
.dsb .dsb-chip{border:1px solid var(--ring);background:var(--surface);color:var(--ink);border-radius:999px;padding:7px 14px;font-size:14px;cursor:pointer;font-family:inherit;line-height:1.2}
.dsb .dsb-chip[aria-pressed="true"]{background:var(--ink);color:var(--surface);border-color:var(--ink);font-weight:600}
.dsb .dsb-aviso{background:var(--warnbg);color:var(--warnink);border:1px solid var(--warnring);border-radius:8px;padding:10px 14px;font-size:14px;margin-bottom:14px;display:flex;gap:10px;align-items:flex-start}
.dsb .dsb-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin-bottom:12px}
.dsb .dsb-card{background:var(--surface);border:1px solid var(--ring);border-radius:10px;padding:14px 16px}
.dsb .dsb-kpi .rot{font-size:13px;color:var(--ink2);display:flex;gap:6px;align-items:center}
.dsb .dsb-kpi .val{font-size:30px;font-weight:700;margin:6px 0 4px;letter-spacing:-.01em;line-height:1.15}
.dsb .dsb-kpi .det{font-size:13px;color:var(--ink2)}
.dsb .delta.up{color:var(--good)} .dsb .delta.down{color:var(--crit)}
.dsb .dsb-kpi.crit .val{color:var(--crit)}
.dsb .dsb-grid2{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-bottom:12px}
.dsb .dsb-card h2{font-size:15px;font-weight:700;margin:0 0 2px}
.dsb .nota{font-size:12px;color:var(--ink2);margin-bottom:8px}
.dsb .dsb-legenda{display:flex;gap:14px;font-size:13px;color:var(--ink2);margin:4px 0 6px}
.dsb .dsb-legenda i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px;vertical-align:-1px}
.dsb svg{display:block;width:100%;height:auto;overflow:visible}
.dsb svg text{font-family:inherit;fill:var(--ink2);font-size:12px}
.dsb svg .val{fill:var(--ink);font-variant-numeric:tabular-nums}
.dsb svg .nome{fill:var(--ink);font-size:13px}
.dsb .hit{fill:transparent}
.dsb table{width:100%;border-collapse:collapse;font-size:14px}
.dsb th{font-size:12px;color:var(--ink2);text-align:left;font-weight:600;border-bottom:1px solid var(--axis);padding:6px 8px}
.dsb td{padding:7px 8px;border-bottom:1px solid var(--grid);font-variant-numeric:tabular-nums}
.dsb td.d,.dsb th.d{text-align:right}
.dsb .dsb-rodape{font-size:12px;color:var(--ink2);margin-top:10px;line-height:1.5}
.dsb .dsb-tip{position:fixed;pointer-events:none;background:#191919;color:#fff;font-size:13px;padding:8px 10px;border-radius:6px;opacity:0;transition:opacity .08s;z-index:9999;line-height:1.45;max-width:280px}
@media (max-width:900px){.dsb .dsb-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}.dsb .dsb-grid2{grid-template-columns:1fr}}
@media (max-width:480px){.dsb .dsb-kpi .val{font-size:22px}.dsb .dsb-card{padding:12px}.dsb table{font-size:13px}.dsb td,.dsb th{padding:6px 4px}
  .dsb .so-tela-grande{display:none}.dsb .dsb-chips{width:100%}.dsb .dsb-chip{flex:1;padding:7px 6px;font-size:13px}}
</style>~' );
END pkb_css;
--
-- ---------------------------------------------------------------------
-- Estrutura da página (os números são preenchidos pelo script)
-- ---------------------------------------------------------------------
PROCEDURE pkb_estrutura IS
BEGIN
   htp.p( q'~<div class="dsb" id="dsb">
  <div class="dsb-top">
    <div>
      <div class="dsb-tit">Análise do barracão</div>
      <div class="dsb-sub" data-r="sub"></div>
    </div>
    <div class="dsb-chips" role="group" aria-label="Período">
      <button type="button" class="dsb-chip" data-p="mes">Este mês</button>
      <button type="button" class="dsb-chip" data-p="ant">Mês passado</button>
      <button type="button" class="dsb-chip" data-p="tri">Últimos 3 meses</button>
      <button type="button" class="dsb-chip" data-p="ano">Ano</button>
    </div>
  </div>
  <div class="dsb-aviso" data-r="aviso" style="display:none"></div>
  <div class="dsb-kpis" data-r="kpis"></div>
  <div class="dsb-card" style="margin-bottom:12px">
    <h2>Faturamento por mês</h2>
    <div class="nota">Soma dos itens de fretes e vendas (sem cancelados), pela data do frete ou da venda. Em destaque, os meses do período escolhido.</div>
    <div class="dsb-legenda"><span><i style="background:var(--s1)"></i>Fretes</span><span><i style="background:var(--s2)"></i>Vendas</span></div>
    <div data-r="mensal"></div>
  </div>
  <div class="dsb-grid2">
    <div class="dsb-card">
      <h2>Maiores clientes no período</h2>
      <div class="nota">Fretes + vendas. Os 8 maiores e o restante somado em "Outros".</div>
      <div data-r="top"></div>
    </div>
    <div class="dsb-card">
      <h2>A receber por tempo de atraso</h2>
      <div class="nota">Posição de hoje. Conta do vencimento da parcela, ou da data do título quando é à vista.</div>
      <div data-r="idade"></div>
    </div>
  </div>
  <div class="dsb-card">
    <h2>Maiores devedores</h2>
    <div class="nota">Posição de hoje: títulos a receber em aberto, somados por cliente.</div>
    <div data-r="devedores"></div>
  </div>
  <div class="dsb-rodape" data-r="rodape"></div>
  <div class="dsb-tip" data-r="tip" role="tooltip"></div>
</div>~' );
END pkb_estrutura;
--
-- ---------------------------------------------------------------------
-- Script: períodos, indicadores e gráficos em SVG (sem biblioteca)
-- ---------------------------------------------------------------------
PROCEDURE pkb_script IS
BEGIN
   htp.p( q'~
const R = document.getElementById('dsb');
const el = n => R.querySelector('[data-r="' + n + '"]');
const HOJE = new Date(D.hoje + 'T00:00:00');
const CM = D.hoje.slice(0, 7);
const brl = v => v.toLocaleString('pt-BR', {style:'currency', currency:'BRL'});
const brl0 = v => v.toLocaleString('pt-BR', {style:'currency', currency:'BRL', maximumFractionDigits:0});
const curto = v => Math.abs(v) >= 1e6 ? 'R$ ' + (v/1e6).toLocaleString('pt-BR', {maximumFractionDigits:2}) + ' mi'
                 : Math.abs(v) >= 1e3 ? 'R$ ' + Math.round(v/1e3).toLocaleString('pt-BR') + ' mil'
                 : brl0(v);
const dataBR = s => s.split('-').reverse().join('/');
const MESES = ['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
const MESES_EXT = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];
const nomeMes = m => MESES[+m.slice(5) - 1] + '/' + m.slice(2, 4);
const extMes = m => MESES_EXT[+m.slice(5) - 1];
const esc = s => String(s).replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const nomeCli = id => (D.clientes[id] || ('Cliente ' + id)).trim();
function addMes(m, k){ const [a, b] = m.split('-').map(Number); const d = new Date(a, b - 1 + k, 1);
  return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0'); }
function mesesDe(ini, n){ const r = []; for (let i = 0; i < n; i++) r.push(addMes(ini, i)); return r; }
const ANO = +CM.slice(0, 4), NM = +CM.slice(5);
const PER = {
  mes: {rot: extMes(CM) + '/' + ANO, m: [CM], p: [addMes(CM, -1)], comp: extMes(addMes(CM, -1))},
  ant: {rot: extMes(addMes(CM, -1)) + '/' + addMes(CM, -1).slice(0, 4), m: [addMes(CM, -1)], p: [addMes(CM, -2)], comp: extMes(addMes(CM, -2))},
  tri: {rot: nomeMes(addMes(CM, -2)) + ' a ' + nomeMes(CM), m: mesesDe(addMes(CM, -2), 3), p: mesesDe(addMes(CM, -5), 3), comp: 'os 3 meses anteriores'},
  ano: {rot: NM === 12 ? String(ANO) : 'jan a ' + MESES[NM - 1] + '/' + ANO, m: mesesDe(ANO + '-01', NM), p: mesesDe((ANO - 1) + '-01', NM),
        comp: NM === 12 ? String(ANO - 1) : 'jan a ' + MESES[NM - 1] + '/' + (ANO - 1)},
};

// dica ao passar o mouse
const tip = el('tip');
function mostra(ev, html){ tip.innerHTML = html; tip.style.opacity = 1; move(ev); }
function move(ev){ const x = Math.min(ev.clientX + 14, innerWidth - tip.offsetWidth - 8); tip.style.left = x + 'px'; tip.style.top = (ev.clientY + 14) + 'px'; }
function some(){ tip.style.opacity = 0; }
function ligaTips(root){ root.querySelectorAll('[data-tip]').forEach(e => { e.addEventListener('mouseenter', ev => mostra(ev, e.dataset.tip)); e.addEventListener('mousemove', move); e.addEventListener('mouseleave', some); }); }

// somas
const somaFat = (meses, tipo) => D.fat.filter(r => meses.includes(r.m) && (!tipo || r.t === tipo)).reduce((s, r) => s + r.v, 0);
const somaRec = meses => meses.reduce((s, m) => s + (D.rec[m] || 0), 0);
const diasDe = d => Math.round((HOJE - new Date(d + 'T00:00:00')) / 864e5);
const pct = (v, t) => t ? Math.round(v / t * 100) : 0;

function delta(atual, ant, comp){
  if (!ant) return '<span>sem base em ' + comp + '</span>';
  const p = (atual - ant) / ant * 100;
  return '<span class="delta ' + (p >= 0 ? 'up' : 'down') + '">' + (p >= 0 ? '\u25B2 ' : '\u25BC ')
       + Math.abs(p).toLocaleString('pt-BR', {maximumFractionDigits:0}) + '%</span> em relação a ' + comp;
}~' );
   htp.p( q'~
function kpis(per){
  const P = PER[per];
  const fat = somaFat(P.m), fatAnt = somaFat(P.p);
  const fr = somaFat(P.m, 'F'), ve = somaFat(P.m, 'V');
  const rec = somaRec(P.m), recAnt = somaRec(P.p);
  const aberto = D.aberto.reduce((s, r) => s + r.v, 0);
  const atr = D.aberto.filter(r => diasDe(r.d) > 30);
  const venc = atr.reduce((s, r) => s + r.v, 0);
  el('kpis').innerHTML = `
    <div class="dsb-card dsb-kpi"><div class="rot">Faturado no período</div><div class="val">${brl0(fat)}</div>
      <div class="det">${delta(fat, fatAnt, P.comp)}<br>Fretes ${curto(fr)} · Vendas ${curto(ve)}</div></div>
    <div class="dsb-card dsb-kpi"><div class="rot">Recebido no período</div><div class="val">${brl0(rec)}</div>
      <div class="det">${rec || recAnt ? delta(rec, recAnt, P.comp) : 'Nenhum recebimento lançado'}<br>Pela data do pagamento</div></div>
    <div class="dsb-card dsb-kpi"><div class="rot">A receber em aberto</div><div class="val">${curto(aberto)}</div>
      <div class="det">${D.aberto.length.toLocaleString('pt-BR')} títulos<br>Posição de hoje</div></div>
    <div class="dsb-card dsb-kpi${venc > 0 ? ' crit' : ''}"><div class="rot"><span aria-hidden="true">&#9888;</span> Atrasado há mais de 30 dias</div><div class="val">${curto(venc)}</div>
      <div class="det">${atr.length.toLocaleString('pt-BR')} títulos · ${pct(venc, aberto)}% do que está em aberto</div></div>`;
}

// colunas empilhadas: últimos 12 meses
function mensal(per){
  const box = el('mensal');
  const meses = mesesDe(addMes(CM, -11), 12);
  const sel = PER[per].m;
  const rows = meses.map(m => ({m, f: somaFat([m], 'F'), v: somaFat([m], 'V')}));
  const W = Math.max(box.clientWidth, 280), H = 230, L = W < 500 ? 44 : 52, Rm = 8, T = 18, B = 26;
  const max = Math.max(1, ...rows.map(r => r.f + r.v)) * 1.12;
  const step = niceStep(max / 4);
  const y = v => T + (H - T - B) * (1 - v / (step * 4));
  const bw = (W - L - Rm) / rows.length;
  const barW = Math.min(44, bw * 0.62);
  const fade = getComputedStyle(R).getPropertyValue('--fade').trim() || .3;
  let s = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Faturamento dos últimos 12 meses, fretes e vendas">`;
  for (let i = 0; i <= 4; i++){ const v = step * i, yy = y(v);
    s += `<line x1="${L}" x2="${W - Rm}" y1="${yy}" y2="${yy}" stroke="var(${i ? '--grid' : '--axis'})" stroke-width="1"/>`;
    s += `<text x="${L - 6}" y="${yy + 4}" text-anchor="end">${W < 500 ? curto(v).replace('R$ ', '') : curto(v)}</text>`; }
  rows.forEach((r, i) => {
    const x = L + bw * i + (bw - barW) / 2, on = sel.includes(r.m), op = on ? 1 : fade;
    const yF = y(r.f), yT = y(r.f + r.v);
    if (r.f > 0) s += `<path d="${barra(x, yF, barW, y(0) - yF, r.v > 0 ? 0 : 4)}" fill="var(--s1)" opacity="${op}"/>`;
    if (r.v > 0) s += `<path d="${barra(x, yT, barW, yF - yT - (r.f > 0 ? 2 : 0), 4)}" fill="var(--s2)" opacity="${op}"/>`;
    if (on && r.f + r.v > 0) s += `<text class="val" x="${x + barW / 2}" y="${yT - 6}" text-anchor="middle">${curto(r.f + r.v)}</text>`;
    const rotMes = bw >= 44 ? nomeMes(r.m) : bw >= 26 ? MESES[+r.m.slice(5) - 1] : MESES[+r.m.slice(5) - 1][0].toUpperCase();
    s += `<text x="${x + barW / 2}" y="${H - 8}" text-anchor="middle" ${on ? 'style="fill:var(--ink);font-weight:600"' : ''}>${rotMes}</text>`;
    s += `<rect class="hit" x="${L + bw * i}" y="${T}" width="${bw}" height="${H - T - B}" data-tip="<b>${nomeMes(r.m)}</b><br>Fretes: ${brl(r.f)}<br>Vendas: ${brl(r.v)}<br><b>Total: ${brl(r.f + r.v)}</b>"/>`;
  });
  box.innerHTML = s + '</svg>';
  ligaTips(box);
}
function niceStep(v){ const p = Math.pow(10, Math.floor(Math.log10(v))); const n = v / p; return (n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10) * p; }
// barra vertical com topo arredondado e base reta
function barra(x, y, w, h, r){ if (h <= 0) return ''; r = Math.min(r, h, w / 2);
  return `M${x},${y + h} V${y + r} Q${x},${y} ${x + r},${y} H${x + w - r} Q${x + w},${y} ${x + w},${y + r} V${y + h} Z`; }
// barra horizontal com ponta arredondada
function barraH(x, y, w, h, r){ if (w <= 0) return ''; r = Math.min(r, w, h / 2);
  return `M${x},${y} H${x + w - r} Q${x + w},${y} ${x + w},${y + r} V${y + h - r} Q${x + w},${y + h} ${x + w - r},${y + h} H${x} Z`; }~' );
   htp.p( q'~
function barrasH(box, itens, aria){
  const W = Math.max(box.clientWidth, 260), linha = 30, T = 4;
  const nomeW = Math.min(170, W * 0.34), valW = W < 420 ? 104 : 120, L = nomeW + 8;
  const H = T + itens.length * linha;
  const max = Math.max(...itens.map(i => i.v)) || 1;
  let s = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(aria)}">`;
  itens.forEach((it, k) => {
    const y = T + k * linha, bh = 16, w = (W - L - valW) * it.v / max;
    s += `<text class="nome" x="${nomeW}" y="${y + bh / 2 + 5}" text-anchor="end">${esc(corta(it.n, nomeW))}</text>`;
    s += `<path d="${barraH(L, y + 2, w, bh, 4)}" fill="${it.cor}"/>`;
    s += `<text class="val" x="${L + w + 6}" y="${y + bh / 2 + 6}">${it.rot}</text>`;
    s += `<rect class="hit" x="0" y="${y}" width="${W}" height="${linha}" data-tip="${esc(it.tip)}"/>`;
  });
  box.innerHTML = s + '</svg>';
  ligaTips(box);
}
function corta(t, px){ const max = Math.floor(px / 7.2); return t.length > max ? t.slice(0, max - 1) + '…' : t; }

function topClientes(per){
  const P = PER[per], por = {};
  D.fat.filter(r => P.m.includes(r.m)).forEach(r => por[r.c] = (por[r.c] || 0) + r.v);
  const lista = Object.entries(por).map(([c, v]) => ({c, v})).sort((a, b) => b.v - a.v);
  const total = lista.reduce((s, r) => s + r.v, 0);
  const top8 = lista.slice(0, 8), resto = lista.slice(8);
  const itens = top8.map(r => ({n: nomeCli(r.c), v: r.v, cor: 'var(--s1)',
      rot: curto(r.v) + ' · ' + pct(r.v, total) + '%',
      tip: `<b>${esc(nomeCli(r.c))}</b><br>${brl(r.v)} (${(r.v / total * 100).toLocaleString('pt-BR', {maximumFractionDigits:1})}% do período)`}));
  if (resto.length){ const v = resto.reduce((s, r) => s + r.v, 0);
    itens.push({n: 'Outros (' + resto.length + ')', v, cor: 'var(--muted)', rot: curto(v) + ' · ' + pct(v, total) + '%',
      tip: `<b>Outros ${resto.length} clientes</b><br>${brl(v)}`}); }
  const box = el('top');
  if (!itens.length){ box.innerHTML = '<div class="nota">Sem fretes ou vendas no período.</div>'; return; }
  barrasH(box, itens, 'Maiores clientes do período');
}

function idade(){
  const box = el('idade');
  if (!D.aberto.length){ box.innerHTML = '<div class="nota">Nenhum título a receber em aberto.</div>'; return; }
  const faixas = [
    {n:'A vencer',         f: d => d < 0,               cor:'var(--o1)'},
    {n:'Até 30 dias',      f: d => d >= 0 && d <= 30,   cor:'var(--o2)'},
    {n:'31 a 60 dias',     f: d => d > 30 && d <= 60,   cor:'var(--o3)'},
    {n:'61 a 90 dias',     f: d => d > 60 && d <= 90,   cor:'var(--o4)'},
    {n:'91 a 180 dias',    f: d => d > 90 && d <= 180,  cor:'var(--o5)'},
    {n:'Mais de 180 dias', f: d => d > 180,             cor:'var(--o6)'},
  ];
  const itens = faixas.map(fx => { const rs = D.aberto.filter(r => fx.f(diasDe(r.d))); const v = rs.reduce((s, r) => s + r.v, 0);
    return {n: fx.n, v, cor: fx.cor, rot: curto(v) + ' · ' + rs.length + ' tít.', tip: `<b>${fx.n}</b><br>${brl(v)}<br>${rs.length} títulos`}; });
  barrasH(box, itens, 'A receber por tempo de atraso');
}

function devedores(){
  const box = el('devedores');
  if (!D.aberto.length){ box.innerHTML = '<div class="nota">Nenhum título a receber em aberto.</div>'; return; }
  const por = {};
  D.aberto.forEach(r => { const p = por[r.c] || (por[r.c] = {c: r.c, v: 0, n: 0, d: r.d}); p.v += r.v; p.n++; if (r.d < p.d) p.d = r.d; });
  const lista = Object.values(por).sort((a, b) => b.v - a.v).slice(0, 10);
  box.innerHTML = `<table><thead><tr><th>Cliente</th><th class="d">Títulos</th><th class="d">Em aberto</th><th class="d">Mais antigo</th></tr></thead><tbody>` +
    lista.map(r => `<tr><td>${esc(nomeCli(r.c))}</td><td class="d">${r.n}</td><td class="d">${brl(r.v)}</td><td class="d"><span class="so-tela-grande">${dataBR(r.d)} · </span>${diasDe(r.d).toLocaleString('pt-BR')} dias</td></tr>`).join('') +
    `</tbody></table>`;
}

function aviso(){
  const ult = D.ultimoRecebimento, dias = ult ? diasDe(ult) : null;
  if (dias !== null && dias <= 30) return;
  const box = el('aviso');
  box.innerHTML = '<span aria-hidden="true">&#9888;</span><div><b>' + (ult ? 'Nenhum recebimento lançado desde ' + dataBR(ult) + '.' : 'Nenhum recebimento lançado.')
    + '</b> Enquanto os pagamentos não forem lançados, "Recebido" fica baixo e "A receber" e "Atrasado" ficam acima do real.</div>';
  box.style.display = '';
}

let atual = 'mes';
function render(){
  R.querySelectorAll('.dsb-chip').forEach(b => b.setAttribute('aria-pressed', b.dataset.p === atual));
  el('sub').textContent = 'Período: ' + PER[atual].rot + ' · posição em ' + dataBR(D.hoje);
  kpis(atual); mensal(atual); topClientes(atual); idade();
}
R.querySelectorAll('.dsb-chip').forEach(b => b.addEventListener('click', () => { atual = b.dataset.p; render(); }));
let tmr; addEventListener('resize', () => { clearTimeout(tmr); tmr = setTimeout(render, 150); });
el('rodape').innerHTML = 'Dados de ' + D.extraido + '. Faturado = soma dos itens de fretes e vendas não cancelados. '
  + 'Recebido = pagamentos lançados (à vista e parcelas) pela data do pagamento. Em aberto = valor do título menos o que já foi recebido.';
aviso(); render(); devedores();
~' );
END pkb_script;
--
-- ---------------------------------------------------------------------
-- Região da página 54
-- ---------------------------------------------------------------------
PROCEDURE pkb_html_analise IS
   vc_dados  clob;
BEGIN
   vc_dados := fkg_json_dados;
   --
   pkb_css;
   pkb_estrutura;
   htp.p( '<script>(function(){' );
   htp.prn( 'const D = ' );
   pkb_htp_clob( vc_dados );
   htp.p( ';' );
   pkb_script;
   htp.p( '})();</script>' );
   --
EXCEPTION
   when others then
      htp.p( '<div class="t-Alert t-Alert--warning t-Alert--wizard"><div class="t-Alert-body">'
          || 'Não foi possível montar o dashboard: ' || htf.escape_sc( substr( sqlerrm, 1, 200 ) )
          || '</div></div>' );
END pkb_html_analise;
--
END pk_dashboard;
/
