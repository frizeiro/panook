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
| D5 | Janelas via Accessibility API pública (`AXUIElement`, `kAXWindowsAttribute`), **sem API privada** e sem `CGWindowList`/Gravação de Tela | Segurança e estabilidade entre versões do macOS |
| D6 | Ordem: apps pela ativação mais recente (`NSWorkspace.didActivateApplicationNotification`), janelas de cada app na ordem que o AX devolve (frente → trás) | Aproxima o "mais recente primeiro" sem API privada |
| D7 | Janelas minimizadas entram na lista (marcadas) e são restauradas ao escolher | Senão some janela que o usuário procura |
| D8 | Foco: `kAXRaiseAction` + `kAXMainAttribute` + ativação do app | Caminho público e suficiente para Safari/Terminal |
| D9 | Assinatura **só** com `Apple Development: Felipe Frizeiro`, time `SWAKFB6A2G`, escolhida pelo time no script; aborta se não achar (nunca cai em certificado de outro time) | Identidade pessoal e estável, para o macOS não pedir a permissão a cada build |
| D10 | Código, README, mensagens de commit e UI em **inglês**; este plano em português | Projeto público, descoberta pelo GitHub/Homebrew |
| D11 | Convenção do `SWIFT_CONTEXT.md` (cabeçalho, `// MARK: -`, `///`, testes com prefixo `teste`) | Padrão do autor |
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

- **Objetivo:** `WindowProvider` lê as janelas dos apps `.regular` pelo AX (ignora janelas sem título vazias/auxiliares, sheets e popovers pelo `kAXSubrole` padrão `AXStandardWindow`); `WindowFocuser` restaura, eleva e ativa.
- **Validação:** manual com 2 janelas do Safari e 2 do Terminal.

### E05 — Atalho global e painel

- **Objetivo:** `HotKey` (Carbon), `SwitcherPanel` (`NSPanel` centralizado, ícone + título + nome do app, linha destacada), teclado (Tab/Shift+Tab/setas/Esc/Enter) e confirmação ao soltar `Option`.
- **Validação:** manual; uso real por um dia.

### E06 — Abrir no login, README e polimento

- **Objetivo:** "Launch at Login" no menu via `SMAppService.mainApp`; README final (marca, pane + nook, GIF depois, instalação, permissões e por quê, limitações, alternativa ao AltTab), descrição e topics sugeridos para o GitHub.
- **Validação:** liga/desliga o login; revisão do README.

## Decisões tomadas na implementação

| # | Decisão | Motivo |
|---|---|---|
| D14 | Bundle id `io.github.frizeiro.panook` | Domínio ligado ao GitHub pessoal do autor |
| D15 | Toque rápido em `Option + Tab` vai direto para a janela anterior; o painel só aparece se `Option` ficar segurado por 150 ms | Comportamento do `Cmd + Tab`, sem piscar o painel |
| D16 | A soltura do `Option` é lida por `NSEvent.modifierFlags` num timer de 30 ms que só existe durante a sessão | Funciona antes de o painel virar janela-chave e sem permissão extra (Input Monitoring); parado, nada roda |
| D17 | O Panook se ativa no início da sessão e cede a ativação ao app escolhido (`yieldActivation`); como reforço, pede `kAXFrontmostAttribute` ao app | A ativação cooperativa do macOS 14+ pode recusar a troca vinda de um app em segundo plano |
| D18 | A ordem inicial dos apps vem da pilha de janelas na tela (`CGWindowListCopyWindowInfo`, só o pid do dono) | Primeira troca depois de abrir já faz sentido; ler o pid não exige Gravação de Tela |
| D19 | Timeout de 0,25 s por chamada de AX a cada app | Um app travado não congela o painel |

## Fora do escopo da v1

- Homebrew tap, DMG, notarização e GitHub Releases (depende do Developer ID pessoal).
- Filtro por digitação, atalho configurável, janelas de outros Spaces, janelas em tela cheia de outros Spaces.
- Mac App Store (o sandbox não permite o uso da Acessibilidade para isso).

## Limitações conhecidas

- O AX só enxerga janelas do Space atual; janelas em outros Spaces não aparecem.
- A ordem entre janelas de apps diferentes é por app (D6), não por janela individual.

## Pendências

- Validação manual (E02, E04, E05, E06): conceder a Acessibilidade, alternar entre 2 janelas do Safari e 2 do Terminal (toque rápido, painel, `Shift`, setas, `Esc`, clique, janela minimizada) e ligar/desligar o "Launch at Login".
- A leitura das janelas roda na thread principal a cada sessão; com muitos apps, ou um app lento perto do timeout, o painel pode demorar a abrir. Medir no uso real antes de otimizar.
