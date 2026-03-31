# Gerenciador de Processos do Windows

Aplicativo desktop desenvolvido em **Delphi 10 Seattle** para listar, monitorar e gerenciar processos do Windows.

## Funcionalidades

### Listagem de Processos
- Exibe todos os processos ativos do Windows em uma grid interativa
- **10 colunas informativas**:
  | Coluna | Descrição |
  |--------|-----------|
  | PID | Identificador do processo |
  | Nome | Nome do executável com ícone |
  | Status | Estado atual (Em execução) |
  | Usuário | Dono do processo (ex: `DOMINIO\usuario`) |
  | Arq. | Arquitetura (32-bit ou 64-bit) |
  | Descrição | Descrição extraída do executável |
  | Memória | Uso de memória (Working Set em MB) |
  | Tempo CPU | Tempo de processamento acumulado |
  | Início às | Horário de criação do processo |
  | Caminho | Caminho completo do executável |

### Ícones dos Processos
- Exibe o ícone nativo de cada executável ao lado do nome
- Ícone padrão para processos sem ícone ou sem permissão de acesso

### Filtro em Tempo Real
- Campo de busca que filtra por **nome do processo**, **PID** ou **caminho completo**
- Atualização automática a cada caractere digitado
- Recarrega a lista de processos ao aplicar filtro

### Ordenação de Colunas
- Clique no cabeçalho de qualquer coluna para ordenar
- **Ordenação ascendente** (↑) ou **descendente** (↓)
- Setas indicadoras mostram a coluna e direção da ordenação ativa
- Colunas ordenáveis: PID, Nome, Status, Usuário, Arquitetura, Descrição, Memória, Tempo CPU e Início às

### Redimensionamento de Colunas
- Arraste as bordas do cabeçalho para ajustar a largura de cada coluna
- Larguras iniciais otimizadas para melhor visualização

### Menu de Contexto (Clique Direito)
Clique com o botão direito em qualquer processo para acessar:
- **Exibir mais informações** → Abre janela modal com detalhes completos
- **Finalizar Processo** → Encerra o processo selecionado

### Detalhes do Processo
Janela modal com informações avançadas:
- Nome e PID do processo
- Caminho completo do executável
- Uso de memória (Working Set)
- Quantidade de threads
- Número de handles
- Classe de prioridade
- Horário de início
- Tempo total de CPU

### Finalização de Processos
- Confirmação antes de finalizar qualquer processo
- Tentativa de fechamento forçado (`TerminateProcess`)
- Fallback para fechamento suave (`WM_CLOSE`) se o término forçado falhar
- Mensagens informativas sobre sucesso ou necessidade de privilégios de administrador

## Requisitos

- **Windows** (7 ou superior)
- **Delphi 10 Seattle** (para compilação)
- Privilégios de **Administrador** recomendado para finalizar processos do sistema

## Como Compilar

1. Abra o projeto no **Embarcadero RAD Studio 10 Seattle**
2. Compile com `Ctrl + F9` ou execute com `F9`
3. O executável será gerado na pasta do projeto

Ou via linha de comando:
```cmd
"C:\Program Files (x86)\Embarcadero\Studio\17.0\bin\dcc32.exe" ProcessList.dpr
```

## Estrutura do Projeto

```
listar-processos/
├── ProcessList.dpr      # Arquivo principal do projeto
├── ProcessList.res      # Recursos do projeto
├── UnitMain.pas         # Unit principal (grid, filtro, menu)
├── UnitMain.dfm         # Definição do form principal
├── UnitDetails.pas      # Unit de detalhes do processo
├── UnitDetails.dfm      # Definição do form de detalhes
├── .gitignore           # Arquivo de ignorados do Git
└── README.md            # Este arquivo
```

## Tecnologias Utilizadas

- **VCL (Visual Component Library)** - Interface gráfica
- **WinAPI** - `CreateToolhelp32Snapshot`, `OpenProcess`, `TerminateProcess`
- **PsAPI** - `GetProcessMemoryInfo`, `GetModuleFileNameEx`
- **Version API** - `GetFileVersionInfo`, `VerQueryValue` (descrição dos executáveis)
- **Token API** - `OpenProcessToken`, `LookupAccountSid` (usuário do processo)
- **IsWow64Process** - Detecção de arquitetura 32/64-bit

## Licença

Projeto de estudo e uso pessoal.
