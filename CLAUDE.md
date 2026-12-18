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
- `.github/workflows/build.yml`: gera o projeto, compila sem assinatura e publica o `Remedio.ipa` como artefato

## Status
O código foi escrito sem compilador (não tem macOS disponível) e **ainda não foi compilado**. Próximos passos:
1. Criar o repositório no GitHub (recomendado público, para os minutos de macOS saírem de graça) e dar push.
2. Rodar o workflow e corrigir os erros de compilação (as assinaturas da API do AlarmKit são as mais prováveis de precisar de ajuste) até o artefato IPA sair.
3. Escrever o guia de instalação com SideStore + uma automação do app Atalhos que roda "Atualizar tudo" automaticamente.

Comunique-se com o Gabriel em português do Brasil.
