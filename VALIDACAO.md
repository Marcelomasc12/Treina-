# Validação do mock Treinaê

**Data da nova execução:** 03/12/2026  
**Referência original:** Treinae_Documentacao_API.pdf, v1.0, 30/10/2026 ([PDF incluído em docs](docs/Treinae_Documentacao_API.pdf); a execução dos testes não incluiu uma nova conferência integral do contrato)  
**Ambiente desta execução:** Linux, Python 3.12.16

## Resultado

**36 testes aprovados** na cópia dos arquivos preparada para esta branch, executados em 2,534 segundos com:

```bash
python3 -m unittest discover -s tests -v
```

Verificação de sintaxe também concluída com `python3 -m compileall -q server.py tests`.

## Cobertura dos testes

- Cadastro, normalização/duplicidade de e-mail, login, senha incorreta e perfil sem campos privados.
- Logout de um token sem encerrar outros, expiração do acesso e mudança de senha.
- Recuperação genérica, token de redefinição expirado, uso único e invalidação de acessos.
- Perfil, avatar HTTPS, rejeição de booleanos como inteiros e campos somente leitura.
- CRUD de fichas, IDs preservados/novos, IDs inválidos/repetidos e falhas sem alterações parciais.
- Filtros, paginação e catálogo compartilhado.
- Sessão única em andamento, retomada, cópia da ficha e preservação após edição/exclusão.
- Registro de séries com lacunas permitidas, cargas inválidas e repetição de séries.
- Contadores recalculados e substituição integral dos registros de progresso.
- Conclusão exigindo ao menos uma série, repetição idempotente e imutabilidade após concluir.
- Cancelamento idempotente e exclusão dos cancelados do resumo mensal.
- Resumo vazio, percentual acima de 100%, filtros mensais e mudança de mês no fuso UTC-3.
- Isolamento entre contas com 404 para recursos alheios.
- Persistência após recriar a API a partir do arquivo e ausência de senha em texto puro.
- Limite de login com 429 e Retry-After.
- Criação inicial da conta de demonstração sem duplicação ao repetir.
- Requisições HTTP reais em porta temporária: JSON, CORS, preflight, resposta 204 vazia e erros 400/401/404/500.
- Fluxo completo por HTTP: cadastrar → criar ficha → iniciar → salvar série → concluir → histórico/resumo → excluir ficha → consultar sessão preservada → reabrir dados.

## Escopo e limites da validação

Os testes não foram executados no Windows, no Postman ou em dispositivo/emulador Android. O atalho Windows e a coleção Postman foram preparados para uso local; o conteúdo JSON da coleção foi validado e contém 22 operações. A interface Flutter não foi executada nesta validação.

O envio de e-mail é simulado no terminal; não há provedor de e-mail. O catálogo e as fichas iniciais contêm dados de demonstração, não recomendações de exercícios. Não foi realizado teste de carga nem avaliação para uso em produção.


## Preparação para o GitHub

- `server.py`, `start.bat`, `tests/test_api.py` e a coleção Postman foram preservados como enviados.
- O banco publicado em `data/db.json` foi inicializado com `seed_demo`: uma conta de demonstração, três fichas, nenhum token de acesso ou recuperação e nenhuma sessão.
- As contas particulares, seus hashes de senha e os tokens do banco original não foram enviados ao GitHub.
- A coleção Postman foi conferida como JSON válido, sem tokens preenchidos nas variáveis.
- O banco de demonstração foi testado para persistência, login e listagem das três fichas em uma cópia temporária.
