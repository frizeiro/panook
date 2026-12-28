# Plano — Panook v1

**Panook: the cozy window switcher for macOS.** *Pane* (janela) + *nook* (cantinho aconchegante): o cantinho onde todas as janelas ficam à mão.

## Objetivo

Alternador de janelas para macOS, leve e auditável: um atalho global abre uma lista de **todas as janelas de todos os apps** (ícone do app + título), navegável pelo teclado, e foca a janela escolhida. Substitui o uso do AltTab sem miniaturas e sem Gravação de Tela.

## Decisões assumidas

| # | Decisão | Motivo |
|---|---|---|
| D1 | App de barra de menus (`LSUIElement`), sem ícone no Dock | Fica fora do caminho; só aparece no atalho |
| D2 | Build com **Swift Package Manager** (`swift build` / `swift test`), sem projeto do Xcode; um script empacota o `.app` | Sem `.xcodeproj` como combinado, e com testes (`swift test`), o que `swiftc` puro não dá. Build em `.build/`, o padrão do SwiftPM |
| D3 | Dois alvos: `PanookCore` (lógica pura, testável) e `Panook` (AppKit + Accessibility) | Testar ordenação, filtro e navegação sem depender de janelas reais |
| D4 | Atalho padrão **`Option + Tab`** (com `Shift` volta), segurar `Option` e soltar confirma, `Esc` cancela, setas navegam | Mantém o `Cmd + Tab` nativo intacto. Hotkey via `RegisterEventHotKey` (Carbon, sem permissão) |
| D5 | Janelas via Accessibility API pública (`AXUIElement`, `kAXWindowsAttribute`), **sem API privada** e sem Gravação de Tela; do `CGWindowListCopyWindowInfo` só o pid e a moldura (D18, D20) | Segurança e estabilidade entre versões do macOS |
| D6 | Ordem inicial: pilha da tela, depois app mais recente e ordem do AX; minimizadas por último. Substituída pela ordem por janela da D26 | "Mais recente primeiro" por janela, sem API privada |
| D7 | Janelas minimizadas entram na lista (marcadas) e são restauradas ao escolher | Senão some janela que o usuário procura |
| D8 | Foco: `kAXRaiseAction` + `kAXMainAttribute` + ativação do app | Caminho público e suficiente para Safari/Terminal |
| D9 | Assinatura **só** com `Apple Development: Felipe Frizeiro`, time `SWAKFB6A2G`, escolhida pelo time no script; aborta se não achar (nunca cai em certificado de outro time) | Identidade pessoal e estável, para o macOS não pedir a permissão a cada build |
| D10 | Código, README, mensagens de commit e UI em **inglês**; este plano em português | Projeto público, descoberta pelo GitHub/Homebrew |
| D11 | Convenção Swift do autor (cabeçalho, `// MARK: -`, `///`, testes com prefixo `teste`), repetida no `AGENTS.md` e no `CONTRIBUTING.md` | Padrão do autor, visível para quem contribui |
| D12 | Alvo mínimo: macOS 14 | APIs atuais (`SMAppService`, ativação cooperativa) sem malabarismo |
| D13 | Licença MIT, © 2026 Felipe Frizeiro; nenhum código de outro projeto (AltTab é GPL) | Livre e sem contaminação de licença |

## Etapas

| Etapa | Status | Depende |
|---|---|---|
| E01 Estrutura, build e assinatura | ✅ | — |
| E02 Permissão de Acessibilidade | ✅ código · ⏳ validação manual | E01 |
| E03 Núcleo: modelo, ordem e navegação | ✅ | E01 |
| E04 Leitura das janelas (AX) e foco | ✅ código · ⏳ validação manual | E02, E03 |
| E05 Atalho global e painel | ✅ código · ⏳ validação manual | E04 |
| E06 Abrir no login, README e polimento | ✅ código · ⏳ validação manual | E05 |
| E07 Janelas de outros Spaces (memória de janelas) | ✅ validado | E05 |
| E08 Observadores de janela (`AXObserver`) | ✅ código · ⏳ validação manual | E07 |
| E09 Abas nativas: uma linha por janela | ✅ validado | E08 |
| E10 Títulos mais claros (Safari e Terminal) | ✅ validado | E09 |
| E11 Renomear janelas | ✅ validado | E10 |
| E12 Opção de substituir o `Cmd + Tab` | ✅ validado | E05 |
| E13 Ícone e tela Sobre | ✅ validado | E01 |
| E14 Publicação: README público, versão automática, repositório | ✅ · ⏳ primeiro push (dev) | E13 |
| E15 Regras de título configuráveis e menu reordenado | ✅ código · ⏳ validação manual | E10 |
| E16 Janelas de todos os Spaces pela API interna, com volta ao modo atual | ✅ validado | E07, E09 |
| E17 Internacionalização | ✅ código · ⏳ revisão das traduções | E15 |
| E18 Distribuição: Developer ID, notarização e Homebrew | ✅ scripts · ⏸️ parada por decisão do dev | E14 |

### E01 — Estrutura, build e assinatura

- **Objetivo:** projeto que compila, empacota `Panook.app` assinado e abre um ícone na barra de menus com "Quit".
- **Arquivos:** `Package.swift`, `Sources/Panook/{main,AppDelegate,StatusItemController}.swift`, `Resources/Info.plist`, `scripts/build-app.sh`, `.gitignore`, `LICENSE`, `README.md` (inicial).
- **Validação:** `swift build`; `scripts/build-app.sh`; `codesign -dv --verbose=2 build/Panook.app` mostrando `TeamIdentifier=SWAKFB6A2G`; app abre.

### E02 — Permissão de Acessibilidade

- **Objetivo:** checar `AXIsProcessTrusted`, pedir a permissão com `AXIsProcessTrustedWithOptions` no primeiro uso, mostrar o estado no menu ("Grant Accessibility…" abre Ajustes) e reagir quando ela for concedida.
- **Arquivos:** `Sources/Panook/AccessibilityPermission.swift`, ajuste no `StatusItemController`.
- **Validação:** manual (concede e revoga em Ajustes).

### E03 — Núcleo: modelo, ordem e navegação

- **Objetivo:** `WindowItem` (pid, nome do app, título, minimizada), `AppRecencyTracker` (ordem de ativação), `WindowOrdering` (monta a lista final) e `SelectionCursor` (próximo/anterior circular, começa na 2ª janela como o `Cmd + Tab`).
- **Arquivos:** `Sources/PanookCore/*.swift`, `Tests/PanookCoreTests/*.swift`.
- **Testes:** `swift test --filter PanookCoreTests`.

### E04 — Leitura das janelas (AX) e foco

- **Objetivo:** `WindowProvider` lê as janelas dos apps `.regular` pelo AX, só as de `kAXSubrole` `AXStandardWindow` (ficam de fora sheets, painéis e popovers; janelas sem título entram com o nome do app); `WindowFocuser` restaura, eleva e ativa.
- **Validação:** manual com 2 janelas do Safari e 2 do Terminal.

### E05 — Atalho global e painel

- **Objetivo:** `HotKey` (Carbon), `SwitcherPanel` (`NSPanel` centralizado, ícone + título + nome do app, linha destacada), teclado (Tab/Shift+Tab/setas/Esc/Enter) e confirmação ao soltar `Option`.
- **Validação:** manual; uso real por um dia.

### E06 — Abrir no login, README e polimento

- **Objetivo:** "Launch at Login" no menu via `SMAppService.mainApp`; README final (marca, pane + nook, GIF depois, instalação, permissões e por quê, limitações, alternativa ao AltTab), descrição e topics sugeridos para o GitHub.
- **Validação:** liga/desliga o login; revisão do README.

### E07 — Janelas de outros Spaces

- **Motivo:** no uso real, com apps em tela cheia, só apareciam as janelas do Space atual: o AX (`kAXWindowsAttribute`) não lista janelas de outros Spaces. O foco numa janela de outro Space funciona.
- **Objetivo:** `WindowCache` guarda cada janela vista (identidade por `CFEqual`, id estável); a leitura roda a cada troca de Space, ativação de app e sessão do atalho; janelas fechadas (`invalidUIElement`) e apps encerrados saem. `WindowRecency` ordena por janela usada mais recentemente, em todos os Spaces.
- **Testes:** `WindowRecencyTests`, `WindowOrderingTests`.

### E08 — Observadores de janela

- **Objetivo:** `WindowEventObserver` cria um `AXObserver` por app (`kAXWindowCreatedNotification`, `kAXFocusedWindowChangedNotification`, `kAXMainWindowChangedNotification`) na run loop principal. Janela criada entra na memória na hora; mudança de foco no app ativo atualiza a ordem por janela, inclusive dentro do mesmo app.
- **Ciclo de vida:** observa todos os apps ao abrir e de novo quando a permissão é concedida; apps novos depois de 1 s (com uma segunda tentativa); remove ao encerrar.
- **Validação:** manual (troca de janela com clique e `Cmd + `` dentro do mesmo app; janela nova com `Cmd + N`).

### E09 — Abas nativas

- **Motivo:** com abas nativas (Terminal), cada aba é uma janela própria e o AX só lista a selecionada; a memória de janelas acumulava uma linha por aba.
- **Objetivo:** `TabDetector` (núcleo) marca como aba de fundo a janela que foi listada na época de Space atual, sumiu da lista sem troca de Space e tem a mesma moldura de uma janela do mesmo app que continua listada. A linha leva à janela com a aba selecionada.
- **Fatos medidos:** abas de fundo têm a mesma moldura da selecionada (inclusive em tela cheia); trocar de aba gera só `kAXMainWindowChangedNotification`; o aviso de troca de Space chega antes do aviso de janela.
- **Testes:** `TabDetectorTests`.

### E10 — Títulos mais claros

- **Terminal:** sem o sufixo de tamanho (`— 135×35`).
- **Safari:** título completo (com o grupo de abas, por escolha do dev); domínio da aba atual ao lado do nome do app; ícone do perfil antes dele.
- **Gmail:** "Gmail - <conta>" quando o app tem "Gmail" no nome (app web) ou o título termina em "Gmail" (aba), com qualquer conta.
- **Fonte dos dados:** barra de ferramentas da janela pelo AX — botão de grupos (`TabGroupPickerButton?TabGroup=…&Icon=…`) e campo de endereço (`WEB_BROWSER_ADDRESS_AND_SEARCH_FIELD`). O Safari não expõe o nome do perfil, só o ícone. Leitura medida em 3,5 ms por janela.
- **Testes:** `TitleFormatterTests`.

### E11 — Renomear janelas

- **Objetivo:** item "Rename Windows…" no menu abre uma janela com todas as janelas conhecidas e um campo de nome para cada uma; o nome substitui o título no painel enquanto a janela existir (`WindowAliases` no núcleo).
- **Testes:** `WindowAliasesTests`.

### E12 — Substituir o `Cmd + Tab`

- **Objetivo:** item "Replace ⌘Tab" no menu (desligado por padrão, salvo em `UserDefaults`). Ligado, um event tap de teclado (`CGEvent.tapCreate`, permissão de Acessibilidade) engole só `Cmd + Tab` e `Cmd + Shift + Tab` e repassa todas as outras teclas; a tecla segurada da sessão passa a ser `Cmd`. Desligado, volta o `Option + Tab` via Carbon e o tap é removido.
- **Validação:** manual (toque rápido, painel, `Shift`, setas, `Esc` com `Cmd`; ligar e desligar a opção).

### E13 — Ícone e tela Sobre

- **Ícone (proposta B, "leque"):** `scripts/make-icon.swift` desenha o ícone em todos os tamanhos e gera `Resources/AppIcon.icns` com o `iconutil`; o `build-app.sh` copia para o bundle (`CFBundleIconFile`). Barra de menus: versão monocromática desenhada em código (`StatusIcon`, imagem template).
- **Sobre (versão clássica):** "About Panook" no topo do menu; ícone, nome, subtítulo, versão do bundle, o significado *pane + nook*, botões GitHub e MIT License, copyright. Os links apontam para `github.com/frizeiro/panook`.
- **Propostas:** artefato "Panook: ícone e tela Sobre" (privado do dev).

### E14 — Publicação

- **Versão:** `0.1.<número de commits>`, aplicada pelo `build-app.sh` no `Info.plist` do bundle (`CFBundleVersion` = número de commits). A tela Sobre mostra só a versão curta.
- **Para o público:** README com ícone, recursos, uso, instalação, permissões e limitações; `CONTRIBUTING.md`; dados de exemplo neutros nos testes.
- **Repositório:** `frizeiro/panook`, público, com descrição e tópicos; remoto `origin` pelo alias SSH pessoal. O histórico local foi reescrito antes do primeiro push para tirar dados reais dos exemplos, mantendo os 19 commits.
- **Agentes de IA:** `AGENTS.md` próprio do projeto, com `CLAUDE.md` e `GEMINI.md` como links para ele; sem a pasta `ai/` do mobile-utils.

### E15 — Regras de título configuráveis

- **Objetivo:** as trocas de título (sufixo do Terminal, conta do Gmail) viram regras de troca por regex num arquivo do usuário, `~/Library/Application Support/Panook/rules.json`, criado com as regras padrão. Item "Edit Title Rules…" abre o arquivo; aviso no menu quando há regra inválida ou o arquivo não pode ser lido.
- **Regra:** `app` (bundle id exato ou parte do nome, sem diferenciar maiúsculas; sem `app`, vale para todos), `match` (regex) e `replace` (modelo com `$1`). As regras rodam em ordem, cada uma sobre o resultado da anterior.
- **Arquivos:** `Sources/PanookCore/TitleRules.swift`, `Sources/Panook/TitleRulesFile.swift`, ajustes no `WindowProvider`, `AppDelegate` e `StatusItemController`.
- **Menu:** estado (atalho e permissão), nomes de janelas (renomear e regras), preferências (`Replace ⌘Tab`, abrir no login), Sobre e Sair.
- **Testes:** `TitleRulesTests` (substituem os testes de Terminal e Gmail do `TitleFormatterTests`).
- **Validação:** manual (editar o arquivo, abrir o painel, regex inválida, arquivo apagado).

### E16 — Janelas de todos os Spaces pela API interna

- **Objetivo:** listar as janelas de todos os Spaces assim que o Panook abre, sem visitar cada Space, e saber quais são abas de fundo em qualquer Space.
- **Como:** `PrivateWindowFinder` carrega por `dlsym` o `_AXUIElementCreateWithRemoteToken` (elemento de AX de qualquer janela a partir do id), o `_AXUIElementGetWindow` (número da janela) e o `SLSCopySpacesForWindows` (Spaces da janela). Testa os ids de 0 a 3.000 por app, com limite de 0,3 s por app, fora da thread principal, ao abrir, ao conceder a permissão e quando um app abre.
- **Abas:** janela sem nenhum Space, não minimizada e com o app visível é aba de fundo; sai da lista também no painel.
- **Volta ao modo atual:** sem as funções, ou quando a busca não acha nenhuma janela na maioria dos apps que a API pública lista no Space atual (`AllSpacesLookup.looksBroken`), o Panook fica em modo limitado: a memória de janelas da E07 e o aviso "Limited Mode: Visit Each Space Once" no menu.
- **Preferência:** "Find Windows on All Spaces", ligada por padrão.
- **Fatos medidos (macOS 27.3):** as funções existem; o `CFEqual` reconhece como iguais o elemento da busca e o da API pública; abas de fundo do Terminal e do Finder não têm Space; janelas reais têm um; ids de janela até 970 no Safari; busca em todos os apps abertos em cerca de 380 ms.
- **Testes:** `AllSpacesLookupTests`.
- **Validação:** manual (abrir o Panook com janelas em vários Spaces e telas cheias; abas do Terminal; desligar a preferência).

### E17 — Internacionalização

- **Objetivo:** o app segue o idioma do sistema, ou o mais próximo, com inglês como reserva.
- **Idiomas:** inglês (chave), português do Brasil, espanhol, francês, alemão, italiano, japonês, coreano, chinês simplificado e tradicional.
- **Como:** textos com `String(localized:)`; `Resources/Localizable.xcstrings` (String Catalog, com plural na contagem de regras inválidas) compilado pelo `build-app.sh` com `xcstringstool` em `.lproj`; `CFBundleLocalizations` no `Info.plist`.
- **Fatos medidos:** pt-PT recebe pt-BR; es-MX, espanhol; zh-HK e zh-TW, chinês tradicional; ru, inglês; com ru e es na ordem, espanhol.
- **Testes:** `LocalizationCatalogTests` (toda chave em todos os idiomas, mesmos `%@`/`%lld`, idiomas iguais aos do `Info.plist`).
- **Validação:** revisão das traduções por falantes; conferir o layout da tela Sobre e da janela de renomear em alemão e japonês.

### E18 — Distribuição

- **Objetivo:** instalar com `brew install --cask frizeiro/tap/panook`, sem aviso do Gatekeeper.
- **Status:** scripts prontos; a primeira release (certificado, notarização, release no GitHub e tap) fica para depois, por decisão do dev.
- **Contexto:** desde setembro de 2026 o Homebrew desativa casks que falham no Gatekeeper, e o `--no-quarantine` foi descontinuado; sem Developer ID e notarização, a cask não serve.
- **Build:** `SIGNING=distribution scripts/build-app.sh` assina com a identidade "Developer ID Application" do time `TEAM_ID` (variável de ambiente; padrão `SWAKFB6A2G`), com carimbo de tempo seguro e binário universal (arm64 e x86_64).
- **Release:** `scripts/release.sh` exige a árvore limpa, gera `build/Panook-<versão>.zip`, notariza (`notarytool`, perfil `panook-notary` no chaveiro), grampeia, confere com `spctl` e escreve `build/panook.rb`. Não publica: a tag, a release no GitHub e o tap ficam com o dev.
- **Passos do dev, uma vez:** criar a identidade "Developer ID Application" (Xcode › Settings › Accounts › Manage Certificates); `xcrun notarytool store-credentials panook-notary --apple-id <e-mail> --team-id SWAKFB6A2G` com uma senha de app; criar o repositório `frizeiro/homebrew-tap`.
- **Depois:** GitHub Actions para a release (certificado e credenciais nos secrets); o repositório oficial do Homebrew quando o projeto tiver a popularidade mínima exigida.

## Decisões tomadas na implementação

| # | Decisão | Motivo |
|---|---|---|
| D14 | Bundle id `io.github.frizeiro.panook` | Domínio ligado ao GitHub pessoal do autor |
| D15 | Toque rápido em `Option + Tab` vai direto para a janela anterior; o painel só aparece se `Option` ficar segurado por 150 ms | Comportamento do `Cmd + Tab`, sem piscar o painel |
| D16 | A soltura do `Option` é lida por `NSEvent.modifierFlags` num timer de 30 ms que só existe durante a sessão | Funciona antes de o painel virar janela-chave e sem permissão extra (Input Monitoring); parado, nada roda |
| D17 | O Panook se ativa no início da sessão e cede a ativação ao app escolhido (`yieldActivation`); como reforço, pede `kAXFrontmostAttribute` ao app | A ativação cooperativa do macOS 14+ pode recusar a troca vinda de um app em segundo plano |
| D18 | A ordem inicial dos apps vem da pilha de janelas na tela (`CGWindowListCopyWindowInfo`, só o pid do dono) | Primeira troca depois de abrir já faz sentido; ler o pid não exige Gravação de Tela |
| D19 | Timeout de 0,25 s por chamada de AX, na leitura e no foco | Um app travado não congela o Panook |
| D20 | A posição de cada janela na pilha vem do casamento entre o AX (pid + posição + tamanho) e o `CGWindowListCopyWindowInfo` (pid + bounds), com tolerância de 1 ponto | Toque rápido volta à janela anterior mesmo dentro do mesmo app; pid e bounds não exigem Gravação de Tela |
| D21 | `Esc` devolve a ativação ao app que estava na frente; perder o foco do painel por clique fora não devolve | O usuário volta para onde estava; no clique ele já escolheu outro lugar |
| D22 | Sem a permissão, o atalho pede a Acessibilidade uma vez por execução; depois só o menu indica o estado | Não repetir o alerta do sistema |
| D23 | Se o `Option + Tab` não puder ser registrado (outro app já o usa), o menu mostra "Shortcut In Use by Another App" | Falha visível em vez de silêncio |
| D24 | O `build-app.sh` monta e assina o bundle numa pasta temporária e só substitui o `build/Panook.app` depois de assinado | Uma falha de assinatura não apaga o último app bom |
| D25 | (Revista pela D40) Janelas de outros Spaces vêm de uma memória das janelas já vistas (E07), com API pública; janelas de Spaces não visitados desde que o Panook abriu só aparecem depois de uma visita | Escolha do dev entre memória pública e API privada (`_AXUIElementCreateWithRemoteToken`); tentar a pública primeiro |
| D26 | Ordem principal por janela focada mais recentemente (ativação de app, troca de Space e troca pelo Panook); depois pilha da tela; depois app mais recente | Com tela cheia cada Space tem uma janela só, e a pilha não diz qual foi a anterior |
| D27 | `AXObserver` por app para janela criada e foco (E08); a API privada fica de fora por enquanto | Custo quase zero e corrige a ordem dentro do mesmo app; a API privada só evitaria a primeira visita aos Spaces depois de abrir o Panook |
| D28 | Aba de fundo = listada na época de Space atual + sumiu da lista + mesma moldura de janela listada do mesmo app (E09); a releitura após mudança de foco espera 300 ms | Duas telas cheias do mesmo app têm a mesma moldura; a época de Space evita confundir com janela de outro Space |
| D29 | Logs de depuração (`os.Logger`, nível debug, subsistema `io.github.frizeiro.panook`) nos eventos de Space, foco e abas | Diagnóstico no Mac do usuário sem gravar nada em disco |
| D30 | Identificação do Safari pelo ícone do perfil (SF Symbol do botão de grupos) e domínio da aba, com o título completo; Terminal sem o tamanho (E10) | O nome do perfil não é exposto pelo AX; o ícone é o que distingue perfis; o dev preferiu manter o grupo de abas no título |
| D31 | Nomes personalizados por janela, só enquanto a janela existir; sem regras permanentes por título (E11) | Janelas não têm identidade que sobreviva a fechar ou reiniciar; regra por título erraria janelas. Escolha do dev |
| D32 | Substituir o `Cmd + Tab` é opcional e usa event tap só enquanto ligado; sem a permissão, cai para `Option + Tab` (E12) | O macOS reserva o `Cmd + Tab` para o `RegisterEventHotKey`; o tap vê todas as teclas, então fica desligado por padrão e documentado |
| D33 | Janela "Rename Windows" com campos alinhados à direita e título truncado | Layout legível com títulos de tamanhos diferentes |
| D34 | Gmail mostrado como "Gmail - <conta>", tirando pasta e contagem de não lidos | Pedido do dev; a conta é o que distingue janelas do Gmail |
| D35 | Ícone B ("leque") gerado por script Swift + `iconutil`, sem dependências; barra de menus com template desenhado em código; Sobre clássica (E13) | Escolha do dev entre quatro ícones e duas telas |
| D36 | Versão `0.1.<número de commits>`, calculada no build | Pedido do dev; sem passo manual de versão |
| D37 | Instruções de agentes centralizadas num `AGENTS.md` próprio, em inglês; `CLAUDE.md` e `GEMINI.md` são links relativos para ele; sem `ai/context/` | Pedido do dev; projeto público, que não depende do mobile-utils |
| D38 | Regras de título num arquivo JSON editado fora do app, relido quando a data de modificação muda (checada a cada sessão e ao abrir o menu); arquivo ilegível mantém as regras anteriores; regex inválida é ignorada com aviso (E15) | Pedido do dev; sem tela de edição, sem observar o arquivo em segundo plano e sem quebrar a lista por um erro de digitação |
| D39 | Menu agrupado por função, com Sobre e Sair no fim; o menu se reconstrói ao abrir (E15) | Replace ⌘Tab e Launch at Login são preferências e ficam juntos; renomear e regras tratam de nomes; o aviso das regras e o estado do login ficam sempre atuais |
| D40 | Revê a D25: janelas de todos os Spaces pela API interna (E16), carregada em tempo de execução, com volta automática à memória de janelas e aviso no menu; desligável | Pedido do dev; a lista completa ao abrir vale o risco com o fallback; nenhuma permissão a mais |
| D41 | String Catalog fora do SwiftPM, compilado no `build-app.sh`; 10 idiomas; termos do próprio macOS em cada idioma (E17) | O app é montado à mão, então o catálogo vai direto para o bundle, sem `Bundle.module`; a escolha do idioma fica com o sistema |
| D42 | Distribuição por zip notarizado na GitHub Release e cask num tap próprio; build de distribuição universal (E18) | O Homebrew exige notarização; zip é o formato mais simples para cask; Macs Intel ainda rodam macOS 14 |

## Fora do escopo da v1

- Repositório oficial do Homebrew (exige popularidade mínima); a distribuição pelo tap próprio está na E18.
- Filtro por digitação e atalho configurável.
- Mac App Store (o sandbox não permite o uso da Acessibilidade para isso).

## Limitações conhecidas

- Em modo limitado (sem a API interna, ou com ela desligada), janelas de Spaces não visitados desde que o Panook abriu não aparecem até a primeira visita (D25, D40).

## Pendências

- GitHub Actions para a release (E18): checkout com `fetch-depth: 0` (a versão conta os commits), o certificado Developer ID e as credenciais do `notarytool` nos secrets, e o `scripts/release.sh` como passo principal; o branch principal é `main`.

- Validação manual (E02, E04, E05, E06): conceder a Acessibilidade, alternar entre 2 janelas do Safari e 2 do Terminal (toque rápido, painel, `Shift`, setas, `Esc`, clique, janela minimizada) e ligar/desligar o "Launch at Login".
- A leitura das janelas roda na thread principal a cada sessão; com muitos apps, ou um app lento perto do timeout, o painel pode demorar a abrir. Medir no uso real antes de otimizar.
