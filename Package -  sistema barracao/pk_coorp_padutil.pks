create or replace package pk_coorp_padutil is

 
  function fkg_mask_cpf (p_maskcpf in number) return varchar2; 
 
  function fkg_mask_cnpj ( p_cnpjraiz    in number
                         , p_cnpjfilial  in number
                         , p_cnpjdv      in number
                         ) return varchar2;
                         
                                              
  function fkg_mask_vlr (en_vlr in number) return varchar2;
  
  
  function fkg_dominio( en_dominio dominio.dominio%type
                        , en_vlr     dominio.vlr%type
                        ) return varchar2;
  
  
end pk_coorp_padutil;
/
