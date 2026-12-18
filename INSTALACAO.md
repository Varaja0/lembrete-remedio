# Como instalar o app Remédio no iPhone

O app não está na App Store. Ele é instalado com o **SideStore**, usando um Apple ID gratuito. Você só vai precisar do PC uma vez, na instalação. Depois disso, tudo é feito no iPhone.

**Requisitos:** iPhone com **iOS 26 ou mais novo** (o alarme usa o AlarmKit) e PC com Windows 10/11 de 64 bits (não serve Windows em ARM).

---

## Parte 1: instalar o SideStore (uma vez só, com o PC)

### No iPhone
1. Instale o **LocalDevVPN** pela App Store: [apps.apple.com/app/id6755608044](https://apps.apple.com/app/id6755608044) (desenvolvedor: Coxson Engineering). É ele que deixa o SideStore instalar e renovar apps sem o PC.
2. Abra o LocalDevVPN e permita adicionar a configuração de VPN.

### No PC
3. Instale o **iTunes direto do site da Apple** (apple.com/itunes), não o da Microsoft Store.
4. Baixe e instale o **iloader** (de preferência o instalador `.msi`). O link está em [docs.sidestore.io](https://docs.sidestore.io/docs/installation/prerequisites).
5. Ligue o iPhone no PC pelo cabo. No iPhone, toque em **Confiar** e digite o código de desbloqueio.
6. Abra o iloader e entre com o seu **Apple ID**. Pode ser o normal: o iloader não guarda a senha.
7. Escolha **Install SideStore (Stable)** e espere terminar. O iloader também coloca no iPhone o "pairing file", que o SideStore precisa para funcionar sem o PC.

### De volta ao iPhone
8. Vá em **Ajustes > Privacidade e Segurança > Modo de Desenvolvedor**, ative e reinicie o iPhone quando ele pedir.
9. Vá em **Ajustes > Geral > VPN e Gerenciamento de Dispositivos**, toque no seu Apple ID e em **Confiar**.
10. Abra o **LocalDevVPN** e conecte.
11. Abra o **SideStore** e entre com o **mesmo Apple ID** do passo 6.

> **LocalDevVPN "não disponível na sua região"?** Ele sumiu da App Store do Brasil. Use o **WireGuard** no lugar:
> 1. Instale o **WireGuard** pela App Store (desenvolvedor: WireGuard Development Team).
> 2. No SideStore: **Settings > User Customizations > Export WireGuard Config** e abra o arquivo no WireGuard para importar o túnel.
> 3. No SideStore: **Settings > User Customizations > EMProxy (WireGuard) Server** ligado. Feche e abra o SideStore de novo.
> 4. No SideStore: **Settings > Developer Options > Start EMProxy**.
> 5. No WireGuard, ligue o túnel do SideStore. Para ele ficar sempre ligado, edite o túnel e ative **Sob Demanda** em Wi-Fi e Celular.
> 6. No SideStore: **Settings > Connection Config**, desligue **Use Local VPN** e preencha **Device IP** `10.7.0.1` (é o "Allowed IPs" do túnel no WireGuard, não o "Addresses") e **RemotePair Port** `49152`. Toque em **Confirm**.
> 7. Para instalar ou renovar: **Settings > Developer Options > Start EMProxy** e, sem sair do SideStore, faça a instalação.
>
> Daqui em diante, onde este guia diz "LocalDevVPN conectado", leia "túnel do WireGuard ligado".

> **Erro ao entrar no SideStore: "ADI native error (-45063)"?** É um problema do SideStore com a Apple desde 20/11/2026. Não fique tentando de novo, e se ele oferecer revogar certificados, escolha **Continue Without Revoking**. O contorno que funcionou:
> 1. **Settings > User Customizations**: desligue **On-Device Anisette**. Feche o SideStore por completo e abra de novo.
> 2. **Settings > Anisette Servers**: escolha **SideStore (New)** e desligue **Auto Rotation** (no fim da lista).
> 3. **User Customizations > Anisette Client Configuration > Remote Server Sync**: toque em **Fetch** e depois em **Save as Overrides**. Nunca use "Reset to Defaults" nessa tela.
> 4. **User Customizations > Reset adi.pb**: deixe **Keep Headers** marcado e toque em **Reset & Sign Out**.
> 5. Feche o SideStore por completo, abra e entre uma vez só. Se falhar, troque o servidor para `mac-ani.jkcoxson.com` e repita os passos 3 a 5.

> Se o SideStore pedir o pairing file, ele está em **Arquivos > No Meu iPhone > SideStore > ALTPairingFile.mobiledevicepairing**. Se der erro de "pairing file inválido", abra o iloader no PC, entre em **Manage Pairing File** e clique em **Place**.

---

## Parte 2: instalar o app Remédio

### Levar o IPA para o iPhone
Escolha um destes jeitos:

- **Pelo cabo, com o iTunes (sem nuvem):** ligue o iPhone no PC e abra o iTunes. Clique no ícone do iPhone e depois em **Compartilhamento de Arquivos** (ou **Arquivos**). Escolha **SideStore** e arraste o `Remedio.ipa` (está em `Documentos\Remedio IPA`) para a lista de documentos dele. No iPhone, o arquivo aparece em **Arquivos > No Meu iPhone > SideStore**.
- **Direto no iPhone:** no Safari, entre em [github.com/Varaja0/lembrete-remedio/actions](https://github.com/Varaja0/lembrete-remedio/actions), logado na sua conta, e abra o build mais recente com ✅. Em **Artifacts**, baixe o **Remedio-ipa**. Ele vem como `.zip`: no app Arquivos, toque nele para extrair o `Remedio.ipa`.

### Instalar
1. Confira se o **LocalDevVPN está conectado**.
2. No SideStore, vá na aba **My Apps**, toque no **+** lá em cima e escolha o `Remedio.ipa`.
3. Espere instalar. O app **Remédio** aparece na tela inicial.

### Primeiro uso
1. Abra o Remédio e toque em **Permitir**. Aceite tanto os **alarmes** quanto as **notificações**: sem as duas permissões, o app não consegue te avisar direito.
2. Cadastre os remédios e os horários.
3. Teste: crie um horário para daqui a 2 minutos e confira se o alarme toca, se o botão **Tomei** funciona e se as notificações insistentes param depois de marcar.

---

## Parte 3: renovação automática (importante!)

Com um Apple ID gratuito, **a assinatura dos apps vence a cada 7 dias**. Se vencer, o app não abre mais, e **o alarme não toca**. O SideStore renova a assinatura sem o PC, e dá para deixar isso automático com o app **Atalhos**:

1. Abra o **Atalhos** e vá na aba **Automação**.
2. Toque em **+** > **Hora do Dia**.
3. Escolha um horário em que o iPhone costuma estar desbloqueado e no Wi-Fi (por exemplo, 12:00), marque **Diariamente** e selecione **Executar Imediatamente**. Assim ele não pede confirmação.
4. Toque em **Seguinte** > **Nova Automação em Branco**.
5. Adicione a ação **Abrir App** e escolha **LocalDevVPN**. Isso garante que a VPN esteja ligada.
6. Adicione a ação **Aguardar** com 5 segundos.
7. Adicione a ação do SideStore **Refresh All Apps** (Atualizar todos os apps). Procure por "SideStore" na lista de ações.
8. Salve.

Pronto: todo dia ele renova sozinho, bem antes dos 7 dias vencerem.

**Rede de segurança:** o próprio app Remédio avisa por notificação **24 horas e 2 horas antes** de a assinatura vencer, e mostra a data de validade na tela principal. Se receber esse aviso, abra o LocalDevVPN, depois o SideStore, e toque em **Refresh All**.

---

## Atualizar o app depois de uma mudança no código

Cada push na branch `main` gera um IPA novo no GitHub Actions. Para atualizar, baixe o IPA novo e instale de novo pelo SideStore (aba **My Apps** > **+**). Os remédios e o histórico continuam lá.

## Limites do Apple ID gratuito
- No máximo **3 apps** instalados por sideload ao mesmo tempo, contando o próprio SideStore.
- No máximo **10 App IDs** novos por semana. Reinstalar o mesmo app não gasta outro.
- Assinatura válida por **7 dias**. Por isso existe a Parte 3.

## Problemas comuns
- **Erro ao instalar ou renovar:** confira se o LocalDevVPN está conectado e se o Wi-Fi está ligado. Feche e abra de novo o SideStore e o LocalDevVPN.
- **O app não abre ("não está mais disponível"):** a assinatura venceu. Conecte o LocalDevVPN e toque em **Refresh All** no SideStore.
- **O alarme não toca:** veja em **Ajustes > Remédio** se os alarmes e as notificações estão permitidos.
