# Treinaê — Aplicativo de Controle de Treinos

**Aluno:** Marcelo Negrão Mascarenhas Filho  
**Professor:** Malfatti  
**Disciplina:** Desenvolvimento Mobile 2

## Sobre o projeto

O Treinaê é um aplicativo desenvolvido em Flutter para organizar fichas de treino e acompanhar sua execução. Permite cadastrar exercícios, registrar cargas e repetições, controlar o tempo de descanso e consultar o histórico dos treinos realizados.

O aplicativo possui login, cadastro, recuperação de senha, Home, perfil, gerenciamento de fichas, execução de treinos e histórico com filtros por mês e ficha.

## Branches de apoio

Além do código do aplicativo, o repositório possui duas branches de apoio:

- **[design-system](https://github.com/Marcelomasc12/Treina-/tree/design-system):** componentes visuais, temas e exemplos de uso do Design System.
- **[mock](https://github.com/Marcelomasc12/Treina-/tree/mock):** servidor de testes em Python, banco de demonstração, testes automatizados, coleção Postman e contrato da API em PDF.

## Organização do código

As funcionalidades ficam em `lib/scenes`, separadas por cena. Cada cena organiza suas responsabilidades nos seguintes arquivos:

| Parte | Responsabilidade |
| --- | --- |
| **View** | Constrói a interface e recebe as interações do usuário. |
| **ViewModel** | Controla o estado da tela, as validações, o carregamento e os erros. |
| **Server** | Realiza as operações de comunicação necessárias à cena. |
| **Factory** | Cria a cena e conecta suas dependências. |
| **Coordinator** | Controla a navegação entre as telas. |

Outras partes do projeto:

- **`lib/storage`:** armazenamento local da sessão, permitindo recuperar o acesso enquanto ele estiver válido.
- **`lib/main.dart`:** inicialização do aplicativo, temas e rotas.
- **`packages/treinae_design_system`:** componentes visuais reutilizáveis, cores, campos e botões usados pelas telas.
- **`packages/treinae_core`:** modelos compartilhados, cliente HTTP, tratamento de resultados e erros e recursos de autenticação.

O Design System fornece a aparência dos componentes. Os dados de usuários, fichas e sessões são obtidos pela API.

## Como funciona

Ao realizar uma ação, a View aciona o ViewModel, que utiliza o Server da cena para consultar ou atualizar os dados. O resultado atualiza o estado e a interface. Quando é necessário abrir outra tela, a navegação é realizada pelo Coordinator.

Durante os testes, a API é fornecida pelo mock. Ele recebe as requisições do aplicativo e salva os dados em um arquivo JSON.

## Como executar

### 1. Iniciar o mock

É necessário ter **Python 3.10 ou superior**.

Baixe a branch `mock` em uma pasta separada do aplicativo. Mantenha os arquivos e as pastas `data` e `tests` na estrutura disponibilizada.

No Windows, abra `start.bat` ou execute na pasta do mock:

```powershell
py -3 server.py
```

Mantenha o servidor aberto enquanto utiliza o aplicativo. Para verificar seu funcionamento, acesse:

```text
http://127.0.0.1:8080/health
```

### 2. Iniciar o aplicativo

Com o Flutter instalado, execute na raiz do projeto:

```powershell
flutter pub get
flutter run -d chrome
```

Endereços utilizados para acessar o mock:

| Ambiente | Endereço |
| --- | --- |
| Chrome no mesmo computador | `http://127.0.0.1:8080` |
| Emulador Android padrão | `http://10.0.2.2:8080` |

### Conta de demonstração

- **E-mail:** `marcelo@treinae.dev`
- **Senha inicial:** `Treinae#2026`

Se a senha dessa conta já tiver sido alterada no banco local, utilize a senha atual.

## Persistência e histórico

Os dados do mock permanecem salvos após reiniciar o servidor. As sessões concluídas aparecem no histórico e atualizam o resumo mensal. Cancelar uma sessão não a contabiliza como treino concluído.

## Verificação do código

Na raiz do aplicativo:

```powershell
flutter analyze lib
```

As instruções dos testes automatizados e o contrato da API estão disponíveis na branch `mock`.