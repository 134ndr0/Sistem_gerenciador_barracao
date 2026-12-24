CREATE OR REPLACE package          pk_printvenda is


  function fkg_nrovenda (en_venda_id  venda.venda_id%type) return number;

  procedure pkb_html_pedvenda( en_venda_id  venda.venda_id%type
                             , sv_sistema   out nocopy varchar2
                             , sv_processo  out nocopy varchar2
                             , sv_msg_erro  out nocopy varchar2
                             , sn_cd_erro   out nocopy number
                             );



end pk_printvenda;
/
