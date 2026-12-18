# Lembrete de Remédio (app iOS)

App iOS pessoal do Gabriel para lembrar de tomar remédio. Ele é instalado por sideload (SideStore, Apple ID gratuito), não pela App Store. O Gabriel usa **Windows** e não tem Mac, então o app só é compilado no GitHub Actions.

## Comportamento
- Até 5 remédios, cada um com vários horários. Dá pra adicionar, editar e remover.
- Na hora da dose, toca um alarme do AlarmKit (iOS 26+) com os botões "Parar" e "Tomei". "Tomei" usa `MarkTakenIntent`.
- Se a dose não for marcada, dispara notificações locais a cada `nagIntervalMinutes`, até `nagCount` vezes. A ação "Tomei" na notificação marca a dose e cancela as restantes.
- O iOS limita a 64 notificações pendentes, então elas são reagendadas (janela de 14 dias, ordenadas por data, até 62) sempre que o app abre ou uma dose é marcada.
- Lê o `embedded.mobileprovision` para saber quando a assinatura do SideStore vence e avisa 24h e 2h antes.
- Os dados ficam em JSON no UserDefaults.

## Estrutura
- `project.yml`: spec do XcodeGen (o `.xcodeproj` não é versionado)
- `Remedio/`: código SwiftUI
- `INSTALACAO.md`: guia de instalação no iPhone
- `.github/workflows/build.yml`: gera o projeto, compila sem assinatura e publica o `Remedio.ipa` como artefato

## Status
Repositório: https://github.com/Varaja0/lembrete-remedio (público). Em 2026-12-18 o primeiro build passou (Xcode 26.6, sem warnings) e gerou o `Remedio.ipa` como artefato do workflow. Em 2026-12-18 o app foi instalado no iPhone 15 Pro do Gabriel (iOS 26.4.2) pelo SideStore, usando WireGuard + EMProxy (o LocalDevVPN não está na App Store do Brasil). O nome de exibição é "Remedio", sem acento, porque a Apple recusa "é" no nome do App ID.

Próximos passos:
1. Instalar no iPhone seguindo `INSTALACAO.md` (SideStore via iloader + LocalDevVPN, automação diária no Atalhos) e testar alarme, notificações e o botão "Tomei".

Comunique-se com o Gabriel em português do Brasil.
