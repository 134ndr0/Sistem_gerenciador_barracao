---
name: entrega-sgbfrutas
description: Passo a passo para aplicar alteração no banco SGBFRUTAS (schema CAFRUTAS): fazer backup em PACKAGES/BACKUP, alterar o fonte em PACKAGES, gravar em Windows-1252, compilar e conferir. Use ao compilar package, corrigir objeto inválido ou rodar script no banco.
---

# Entrega de alteração no SGBFRUTAS

O fonte vigente de cada package fica em `PACKAGES/<pasta>/` (regra na skill `padrao-plsql`) e é alterado ali mesmo. Antes da primeira alteração, o fonte anterior vai para `PACKAGES/BACKUP/`, que guarda o backup até o envio ao GitHub. Não existe mais pasta de AL. O código segue a skill `padrao-plsql`.

## Passos

1. **Fonte de partida = banco.** Extraia o objeto atual do banco com `dbms_metadata.get_ddl`, não do repositório: o arquivo em `PACKAGES/` pode estar desatualizado. Pronto quando o fonte atual de cada objeto a alterar está em mãos.

2. **Backup.** Grave o fonte atual, em 1252, em `PACKAGES/BACKUP/<nome>.pks|.pkb` (ex.: `PACKAGES/BACKUP/pk_venda.pkb`). Se o backup já existe, mantenha-o: ele é a versão de antes da primeira alteração desde o último envio ao GitHub. A pasta está no `.gitignore` e nunca sobe. Pronto quando há um backup para cada objeto que será alterado.

3. **Fonte em `PACKAGES/`.** Se o arquivo em `PACKAGES/` difere do banco, substitua-o pelo fonte do banco antes de alterar. Pronto quando o arquivo em `PACKAGES/` é igual ao fonte do banco.

4. **Alteração mínima.** Altere o arquivo em `PACKAGES/`. Mude só o que foi pedido e mantenha o resto do texto idêntico. Se cumprir o pedido muda o comportamento do objeto (esvazia uma rotina, troca o significado de um parâmetro, remove uma funcionalidade), pare e apresente as opções ao usuário antes de seguir. Pronto quando o diff contém só as linhas pedidas: confira com `Compare-Object` entre o backup e o novo arquivo.

5. **Gravar em Windows-1252.** Salve com encoder estrito (`[Text.Encoding]::GetEncoding(1252, EncoderExceptionFallback, ...)`), que falha se algum caractere não couber. Pronto quando o arquivo relido como 1252 é igual ao texto gerado.

6. **Confirmar antes de compilar.** Compilar no SGBFRUTAS altera o sistema em uso: mostre o diff ao usuário e compile só com o aval dele, a menos que ele já tenha autorizado essa compilação.

7. **Compilar lendo 1252.** Rode `.claude/skills/entrega-sgbfrutas/sqlcl.ps1 -Script <arquivo>`, que conecta em `sgbfrutas` com `set encoding windows-1252`. Ler um fonte 1252 como UTF-8 grava `�` no banco.

8. **Conferir.** Pronto quando, para cada objeto entregue:
   - `user_objects.status = 'VALID'` (ou o erro em `user_errors` é anterior e foi relatado);
   - nenhuma linha em `user_source` com `unistr('\FFFD')` ou `unistr('\00EF\00BF\00BD')`;
   - se a alteração tocou acentos, um `dump(..., 1016)` de uma palavra acentuada mostra UTF-8 correto (ex.: `Í` = `c3,8d`).

9. **Scripts avulsos** (correção de dados, drop, DDL). Grave-os na pasta temporária da sessão, não no repositório. Antes de alterar dados, copie as tabelas afetadas para `BKP_<tabela>_<ddmm>` no banco e deixe o comando de desfazer no próprio script.

10. **Relatar.** Arquivos alterados em `PACKAGES/`, backups em `PACKAGES/BACKUP/`, status de cada objeto e qualquer inválido que já existia antes da alteração.

11. **Depois do envio ao GitHub.** Quando as packages alteradas forem enviadas ao GitHub, os backups delas em `PACKAGES/BACKUP/` podem ser apagados: confirme com o usuário antes de apagar.

## Ambiente

- **Conexão salva `sgbfrutas`** = usuário `CAFRUTAS` no Autonomous Database (Oracle 19, AL32UTF8). Sempre `sql.exe -thin`: sem `-thin` o SQLcl tenta OCI e falha.
- **TNS_ADMIN só no processo filho**, apontando para `C:\Oracle\instantclient-basic-windows.x64-23.26.3.0.0\instantclient_23_26\network\admin`. O usuário tem outros bancos no mesmo `tnsnames.ora`: nunca defina TNS_ADMIN no Windows nem no terminal dele.
- **Spool do SQLcl perde acento**: bytes que não existem em 1252 (ex.: o `8D` do `Í`) viram `?`. Para extrair fonte, selecione `asciistr(text)` de `user_source` e troque os `\XXXX` pelo caractere ao gravar o arquivo em 1252.
- **MCP `sqlcl`** (`.mcp.json`) usa a mesma conexão; para compilar arquivo 1252, prefira o `sqlcl.ps1`.
- **ADMIN** é necessário para parâmetros do banco (`alter system`, `alter database`). Não há conexão ADMIN salva: gere o script e o usuário roda.
- O banco está em horário de Brasília (`SYSDATE_AT_DBTIMEZONE = TRUE`, `DBTIMEZONE = America/Sao_Paulo`).
- **APEX**: aplicação 109, workspace `CAFRUTAS`, login customizado pela tabela `USUARIO` (`CD_USU_BD` = `:APP_USER`), não pelos usuários do workspace. Região de página não se edita por SQL: entregue o código para o usuário colar no Page Designer.
- **Backup da aplicação após alterar página.** Sempre que uma página do APEX for alterada (o usuário colou código, criou ou excluiu região), exporte a aplicação e substitua `APEX/f109.sql`: rode `sqlcl.ps1 -Sql "apex export -applicationid 109 -dir <pasta temporária>"` e copie o `f109.sql` gerado para `APEX/`. Pronto quando `APEX/f109.sql` traz a data de hoje no cabeçalho ("Date and Time").
