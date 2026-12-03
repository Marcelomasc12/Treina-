# Treinaê — Mock da API

**Aluno:** Marcelo Negrão  
**Professor:** Malfatti  
**Disciplina:** Mobile 2

Servidor local de testes para o aplicativo Flutter **Treinaê**, desenvolvido no trabalho final de Mobile 2. Simula autenticação, perfil, fichas, execução de treinos, histórico e resumo mensal por meio de **22 operações HTTP**.

A implementação foi originalmente preparada a partir do [contrato da API — PDF](docs/Treinae_Documentacao_API.pdf) (v1.0, 30/10/2026). O documento define as requisições, respostas e regras de comunicação entre o aplicativo Flutter e o servidor. As rotas disponíveis estão documentadas abaixo e na coleção Postman; os testes verificam o comportamento do servidor enviado.

As alterações funcionam: criar uma ficha a adiciona à lista; concluir uma sessão a coloca no histórico e atualiza o resumo mensal. Os dados são guardados em `data/db.json` e continuam disponíveis após fechar e abrir o servidor.

## Organização da branch `mock`

Esta branch contém o servidor de testes na **raiz do repositório**. O código do aplicativo Flutter e do Design System fica nas respectivas branches do projeto.

| Caminho | Finalidade |
| --- | --- |
| [`docs/Treinae_Documentacao_API.pdf`](docs/Treinae_Documentacao_API.pdf) | Contrato da API: requisições, respostas e regras |\n| `server.py` | Servidor HTTP e regras da API |
| `start.bat` | Iniciar o servidor no Windows |
| `data/db.json` | Banco inicial de demonstração, com três fichas e sem sessões ou tokens |
| `tests/test_api.py` | 36 testes automatizados |
| `Treinae_Mock.postman_collection.json` | Coleção com as 22 operações para testar no Postman |
| `VALIDACAO.md` | Resultado da validação e seus limites |
| `.gitignore` | Ignora caches, ambiente virtual e bancos locais adicionais |

Para baixar somente esta branch pelo terminal:

```bash
git clone --branch mock --single-branch https://github.com/Marcelomasc12/Treina-.git treinae_mock
cd treinae_mock
```

Ou abra a branch `mock` no GitHub e use **Code → Download ZIP**. Extraia a pasta antes de executar.

## 1. Como executar no Windows

Você precisa ter **Python 3.10 ou superior** instalado. Não é necessário instalar pacotes com pip, usar Docker ou configurar banco de dados.

1. Clone a branch ou extraia o ZIP inteiro em uma pasta.
2. Abra a pasta que contém `server.py` e `start.bat`.
3. Dê dois cliques em **`start.bat`** e mantenha a janela aberta.
4. No navegador, abra **http://localhost:8080/health**.

Deve aparecer:

```json
{"status": "ok", "version": "1.0.0"}
```

Se preferir iniciar pelo terminal do Android Studio ou VS Code, abra o terminal nessa mesma pasta:

```powershell
py -3 server.py
```

Se o comando `py` não existir, tente `python server.py`. No Linux/macOS, use `python3 server.py`.

Para encerrar, pressione **Ctrl+C** na janela do servidor. Para voltar a usar, execute o mesmo comando ou abra `start.bat` novamente.

**O servidor não abre uma tela de aplicativo.** `/health` serve para conferir que está funcionando; login, cadastro e treinos são operações acessadas pelo Flutter, Postman ou pelos exemplos abaixo.

## 2. Conta de demonstração

| Campo | Valor inicial |
| --- | --- |
| E-mail | `marcelo@treinae.dev` |
| Senha | `Treinae#2026` |
| Meta mensal | 16 |
| Fichas iniciais | Treino A, Treino B e Treino C |
| Histórico inicial | Vazio; aparece após concluir uma sessão |

Esta conta é exclusiva de demonstração e já está incluída no banco inicial da branch. Ela também é criada automaticamente quando o servidor inicia com um banco novo, salvo quando usado `--empty`. Se você alterar a senha, a nova senha continua valendo após reiniciar.

Contas criadas por `POST /auth/register` começam sem fichas e histórico, como prevê o PDF. Não há dados compartilhados entre contas.

Para iniciar sem criar a conta de demonstração:

```powershell
py -3 server.py --empty
```

`--empty` apenas impede a criação automática da conta de demonstração; não apaga dados existentes. Para um banco separado e vazio, use `py -3 server.py --empty --data data/outro_banco.json`.

## 3. Teste rápido no PowerShell

Com o servidor aberto em outra janela, execute no PowerShell:

```powershell
$base = 'http://localhost:8080'
$loginBody = @{ email = 'marcelo@treinae.dev'; password = 'Treinae#2026' } | ConvertTo-Json
$login = Invoke-RestMethod -Method Post -Uri "$base/auth/login" -ContentType 'application/json; charset=utf-8' -Body $loginBody
$headers = @{ Authorization = "Bearer $($login.token)" }

# Perfil, fichas disponíveis e resumo mensal
Invoke-RestMethod -Uri "$base/me" -Headers $headers
$fichas = Invoke-RestMethod -Uri "$base/workouts" -Headers $headers
$fichas.items | Format-Table
Invoke-RestMethod -Uri "$base/summary" -Headers $headers
```

O token é a credencial temporária enviada no cabeçalho `Authorization`. Ele dura 24 horas. Ao expirar, faça login novamente.

### Iniciar, registrar uma série e concluir um treino

Continue na mesma janela do PowerShell, após o login acima. Use uma conta que tenha pelo menos uma ficha e não tenha um treino em andamento:

```powershell
$inicio = @{ workoutId = $fichas.items[0].id } | ConvertTo-Json
$sessao = Invoke-RestMethod -Method Post -Uri "$base/sessions" -Headers $headers -ContentType 'application/json; charset=utf-8' -Body $inicio

$progresso = @{
  performedExercises = @(
    @{
      workoutExerciseId = $sessao.plannedExercises[0].workoutExerciseId
      sets = @( @{ number = 1; weightKg = 20; reps = 10 } )
    }
  )
  note = 'Treino de teste'
} | ConvertTo-Json -Depth 10

Invoke-RestMethod -Method Put -Uri "$base/sessions/$($sessao.id)" -Headers $headers -ContentType 'application/json; charset=utf-8' -Body $progresso
Invoke-RestMethod -Method Post -Uri "$base/sessions/$($sessao.id)/complete" -Headers $headers
Invoke-RestMethod -Uri "$base/sessions" -Headers $headers
Invoke-RestMethod -Uri "$base/summary" -Headers $headers
```

Se houver um treino ativo, consulte `GET /sessions?status=in_progress` e retome essa sessão, ou cancele-a com `DELETE /sessions/ID`. Só pode haver uma sessão em andamento por conta. Um treino de teste concluído quase instantaneamente pode ter duração de 0 segundos.

## 4. Testar com Postman

Importe **`Treinae_Mock.postman_collection.json`** no Postman. A coleção contém as 22 operações. Abra **Entrar** e clique em Send; o token será salvo automaticamente na variável da coleção.

Depois, execute as requisições que deseja testar. Ao criar uma ficha e iniciar uma sessão, seus IDs são salvos automaticamente; o primeiro ID de exercício da sessão também é salvo para o exemplo de registro de séries.

As requisições são exemplos para executar individualmente: concluir e cancelar representam caminhos diferentes; exclusão de ficha, logout e mudança de senha modificam os dados. Na redefinição de senha, preencha `resetToken` com o token mostrado no terminal do servidor.

Variáveis principais: `baseUrl`, `token`, `workoutId`, `workoutExerciseId`, `sessionId`, `resetToken`. O cadastro usa `novo@treinae.dev`; altere o e-mail quando quiser testar uma conta nova.

## 5. Endereços para conectar ao Flutter

| Onde o Flutter está rodando | Endereço da API |
| --- | --- |
| Chrome ou aplicação no mesmo computador | `http://localhost:8080` |
| Emulador Android padrão do Android Studio | `http://10.0.2.2:8080` |
| Celular físico na mesma rede Wi-Fi | `http://IP_DO_SEU_COMPUTADOR:8080` |

Para celular físico, inicie com `py -3 server.py --host 0.0.0.0`, utilize o IPv4 do computador obtido com `ipconfig` e permita a porta 8080 na rede privada do firewall, se solicitado. O celular precisa conseguir alcançar o computador pela rede.

O mock usa HTTP local. Em um app Android que bloquear esse acesso, permita HTTP **apenas na configuração de desenvolvimento** (`android/app/src/debug/AndroidManifest.xml`) dentro do elemento `manifest`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<application android:usesCleartextTraffic="true" />
```

Se já houver `application` no manifesto de debug, acrescente o atributo a esse elemento. Essa configuração é feita no aplicativo Flutter, quando necessária no ambiente de desenvolvimento.

O mock é um projeto separado: não altera o Design System nem depende de ele estar aberto. Para os testes com o aplicativo, mantenha o servidor e o app executando ao mesmo tempo.

## 6. Operações do contrato

| Método | Rota | Sucesso |
| --- | --- | --- |
| GET | `/health` | 200 |
| POST | `/auth/register` | 201 |
| POST | `/auth/login` | 200 |
| POST | `/auth/logout` | 204 |
| POST | `/auth/forgot-password` | 202 |
| POST | `/auth/reset-password` | 204 |
| GET | `/me` | 200 |
| PUT | `/me` | 200 |
| PUT | `/me/password` | 204 |
| GET | `/exercises` | 200 |
| GET | `/workouts` | 200 |
| GET | `/workouts/:id` | 200 |
| POST | `/workouts` | 201 |
| PUT | `/workouts/:id` | 200 |
| DELETE | `/workouts/:id` | 204 |
| POST | `/sessions` | 201 |
| PUT | `/sessions/:id` | 200 |
| POST | `/sessions/:id/complete` | 200 |
| DELETE | `/sessions/:id` | 204 |
| GET | `/sessions` | 200 |
| GET | `/sessions/:id` | 200 |
| GET | `/summary` | 200 |

Somente `/health`, cadastro, login e recuperação/redefinição de senha são públicos. As demais operações exigem `Authorization: Bearer TOKEN`. Respostas 204 não têm corpo.

### Regras implementadas

- Validação de campos obrigatórios, desconhecidos e somente leitura; normalização dos textos e e-mails; limites de números, enumerações e comprimentos do PDF.
- Perfil, fichas e sessões isolados por usuário; recursos de outra conta retornam 404.
- Substituição integral das fichas e do progresso no PUT; atualizações inválidas não deixam registros parciais.
- IDs dos exercícios são preservados ao editar com o mesmo ID; novos exercícios recebem novos IDs.
- Uma sessão ativa por conta; planejamento copiado no início, preservado após editar ou excluir a ficha.
- Séries não realizadas não aparecem; contadores calculados pelo servidor; conclusão exige pelo menos uma série.
- Conclusão e cancelamento repetidos são idempotentes; sessões concluídas são imutáveis.
- Busca, filtros combinados, ordenação e paginação; totais antes da paginação.
- Resumo mensal por `startedAt`, com horário de São Paulo (UTC-3, vigente desde 2019), meta atual, tempo total e percentual que pode ultrapassar 100%.
- Tokens opacos com validade de 24h; logout encerra só o token usado; alteração de senha encerra outros tokens; redefinição encerra todos.
- Limites do PDF: login 10/min/IP; cadastro 5/min/IP; recuperação 5/hora/IP+e-mail; redefinição 10/min/IP; alteração de senha 5/min/conta. Excesso retorna 429 com `Retry-After`.
- Erros no envelope `error`; `fields` aparece somente em 422; JSON malformado retorna 400; falhas inesperadas retornam 500 sem detalhes internos.

## 7. Recuperação de senha simulada

Envie `POST /auth/forgot-password` com `{"email":"marcelo@treinae.dev"}`. A resposta é sempre genérica para e-mails com formato válido. Se a conta existir, o **terminal do servidor** mostrará o token de teste. Ele não aparece na resposta da API.

Copie o token e envie `POST /auth/reset-password` com `{"token":"TOKEN_DO_TERMINAL","newPassword":"NovaSenha#2026"}`. O token vale 30 minutos e só pode ser usado uma vez. Não há envio real de e-mail nem página web de redefinição neste mock.

## 8. Dados e opções

Por padrão, os dados ficam em `data/db.json`. A branch inclui um banco inicial **somente de demonstração**, com a conta acima e três fichas. Os tokens, contas particulares e registros do banco local enviado pelo autor não foram publicados. O arquivo original do autor não foi alterado.

Ao usar o servidor, o banco passa a conter hashes de senhas e tokens. **Não faça commit do banco depois de usar contas particulares.** O `.gitignore` não deixa de rastrear um arquivo já versionado.

Para manter seus testes fora do banco versionado, inicie com um arquivo local separado:

```powershell
py -3 server.py --data data/local.json
```

`data/local.json` está ignorado pelo Git e será criado automaticamente, com a conta de demonstração. O `start.bat` continua usando `data/db.json` por padrão. As senhas são armazenadas com PBKDF2 e salt, sem texto puro.

Para restaurar os dados iniciais, pare o servidor, **renomeie** `data/db.json` para um arquivo de backup e inicie novamente. Um novo banco será criado. Não execute dois servidores usando o mesmo arquivo de dados.

Para mudar a porta: `py -3 server.py --port 8081`. Lembre-se de atualizar o endereço no app e no Postman. Os limites de tentativas são mantidos em memória e recomeçam ao reiniciar; dados e validade dos tokens ficam no arquivo.

Este é um mock para desenvolvimento e apresentação acadêmica. Usa o servidor HTTP da biblioteca padrão do Python e CORS liberado para o Flutter web local. Não é um backend de produção nem deve ser publicado como serviço público.

## 9. Testes automatizados

Na pasta que contém `server.py`:

```powershell
py -3 -m unittest discover -s tests -v
```

No Linux/macOS, troque `py -3` por `python3`. Os testes usam arquivos temporários, sem alterar seus dados. Incluem fluxo de treinos, isolamento entre contas, persistência, expiração, recuperação de senha, limites e requisições HTTP reais com CORS e respostas 204 vazias.

## Arquivos

| Arquivo | Conteúdo |
| --- | --- |
| [`docs/Treinae_Documentacao_API.pdf`](docs/Treinae_Documentacao_API.pdf) | Contrato original da API, v1.0 de 30/10/2026 |\n| `server.py` | Implementação da API e inicialização do servidor |
| `start.bat` | Atalho para iniciar no Windows |
| `Treinae_Mock.postman_collection.json` | Exemplos das 22 operações para importar no Postman |
| `tests/test_api.py` | Testes automatizados |
| `VALIDACAO.md` | Resultados dos testes desta entrega |
| `data/db.json` | Banco inicial de demonstração; atualizado localmente durante o uso |
