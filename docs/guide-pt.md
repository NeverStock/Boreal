# Guia do Boreal

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | **Português** | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Iniciar a monitorização

1. Transfira o DMG e o ficheiro SHA-256 da [versão mais recente](https://github.com/NeverStock/Boreal/releases/latest). [Verifique a imagem](../SECURITY.md) antes de a abrir. Esta versão experimental não tem assinatura Developer ID nem notarização da Apple. Mantenha o Gatekeeper ativo. Pare se a origem for duvidosa, se a soma não coincidir ou se o macOS indicar software malicioso ou danos.

   Para o Boreal 2.30, guarde os dois ficheiros na pasta Descargas. Execute este comando no Terminal e verifique se aparece `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. No macOS 13 ou posterior, abra o DMG e faça duplo clique em **Boreal Installer**. O instalador usa o idioma do sistema. Clique no globo para o alterar. Escolha **Monitorização** → **Instalar Boreal** → **Abrir Boreal**. O Boreal é instalado em `~/Applications` sem privilégios de administrador. O macOS controla as ventoinhas. Feche o instalador e ejete a imagem.

Clique no ícone da barra de menus. O gráfico mostra as temperaturas da CPU e da GPU no último minuto. Em Macs compatíveis com processador Apple, **Potência SoC** estima a potência atual do chip em watts. Não mede o consumo de todo o Mac nem a descarga da bateria.

**0 RPM** indica uma ventoinha parada. Um traço indica que falta a leitura. Nos Macs sem ventoinhas, a secção fica oculta. Consulte os [sensores disponíveis](../COMPATIBILITY.md#reading-the-display).

## Personalizar a barra de menus

Clique na roda dentada ou prima **⌘,** para abrir **Definições**. Em **Idioma**, escolha **Sistema** ou um idioma. Em **Barra de menus**, selecione um modo.

- **Ícone e dados** — Mostra o ícone e os valores em tempo real. Pode ocultar a potência do chip separadamente.
- **Só o ícone** — Mostra o ícone sem números.
- **Ocultar tudo** — Oculta o item. Volte a abrir o Boreal na pasta Aplicações para ver a janela.

O ícone acompanha a ventoinha mais rápida, mesmo sob controlo do macOS. Para se não houver velocidades positivas. A animação pausa quando o ícone está oculto, o ecrã está em repouso ou a redução de movimento está ativa. Se o Boreal não conseguir confirmar a devolução do controlo ao macOS, o aviso tem prioridade.

Ao fechar a última janela, o processo da interface termina. A monitorização continua. Para sair, prima **⌘Q**.

## O calor está a limitar o desempenho do Mac?

Clique em **Limitação térmica** sob o gráfico para ver o estado térmico do macOS e, quando disponíveis, os limites de velocidade e tempo da CPU e o limite térmico da GPU.

| Estado | Significado |
| --- | --- |
| **Não detetada** | Sem sinais neste momento. Uma quebra breve ou um limite num só núcleo pode passar despercebido. |
| **A medir…** | O Boreal está a obter um valor de referência. |
| **Ativa** | O macOS indica pressão térmica grave ou crítica que afeta o desempenho. |
| **Ativa (GPU)** | O controlador térmico da GPU indica um limite de desempenho. |
| **Quebra de desempenho** | O mesmo conjunto de núcleos sob carga elevada passa repetidamente a níveis de desempenho inferiores. |
| **Provável (CPU)** | A quebra coincide com maior pressão térmica ou persiste com a CPU quente. É uma estimativa. |
| **Limite de CPU confirmado** | O macOS limita a velocidade ou o tempo da CPU a menos de 100%. A gestão de energia também pode causar este limite. |
| **Sem dados** | Leitura indisponível. |

Em `Mac17,9`, a função **CPU sob carga** é experimental. Verifica a CPU a cada 4 segundos sob carga e a cada 2 segundos com temperaturas altas. A verificação pausa com pouca carga. Verde indica ausência de sinais, amarelo uma quebra, laranja uma limitação provável e vermelho um limite confirmado. A pressão térmica e os limites da GPU têm prioridade no resumo. A indicação **Sinal de limite CPU** por si só não comprova uma quebra.

Com um perfil de ventoinhas verificado e o Mac frio, o gráfico pode mostrar duas amostras juntas a cada 2 segundos. Mantém ambos os pontos. O controlo e o diagnóstico continuam em cada ciclo. Aumentos de carga, avisos e mudanças de modo surgem de imediato. A monitorização simples mantém o ritmo habitual.

A verificação adicional da CPU exige uma janela visível. A temperatura por si só não ativa o indicador. Consulte os [sinais](../COMPATIBILITY.md#throttling-signals).

## Controlo experimental das ventoinhas

**Monitorização e controlo das ventoinhas** só está disponível no MacBook Pro com M5 Pro identificado por `Mac17,9` em modo arm64 nativo. Requer instalação separada e aprovação de administrador. Leia primeiro o [guia de configuração e recuperação](../CONTROL.md). Para uso diário e relatórios de compatibilidade, escolha **Monitorização**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/pt-dark.png">
    <img src="../images/guides/pt-light.png" width="480" alt="Exemplo simulado com limiar de 85 °C, arranque antecipado e regresso ao macOS a 77 °C">
  </picture>
</p>

Ative **Arrefecimento automático** e escolha 75, 80 ou 85 °C em **Limite principal**. Com o retorno automático ativo, o macOS retoma o controlo após 10 segundos na temperatura de retorno ou abaixo dela. Se a carga voltar a subir, a verificação pode levar até mais 3 segundos. Sem o retorno automático, o arrefecimento por si só não devolve o controlo. Para devolvê-lo manualmente, desative **Arrefecimento automático** e confirme que o macOS assumiu o controlo.

O interruptor **Voltar ao macOS** ativa ou desativa o regresso automático. Clique na temperatura e introduza um número inteiro. Prima **Return** ou mude de campo para guardar. **Esc** cancela. Uma entrada inválida repõe o valor anterior. Com limiar de 85 °C, escolha 55–84 °C em passos de 1 °C. Alterar o limiar mantém a diferença.

A [curva das ventoinhas](../images/guides/pt-curve.png) usa a temperatura mais alta entre CPU e GPU. Com limiar de 85 °C e regresso a 77 °C, o modo **Antecipada** pode iniciar o arrefecimento a 78 °C se o chip consumir pelo menos 35 W durante 3 segundos.

A curva regula as ventoinhas. Os limites térmicos de fábrica mantêm-se. Os picos dependem da carga e da capacidade de arrefecimento. Compare temperaturas, desempenho e rotações no [teste de três minutos do M5 Pro](benchmark.md).

## Procurar atualizações

Desde a versão 2.30, o Boreal procura diariamente versões estáveis no GitHub enquanto está aberto. Desative **Verificar atualizações diariamente** nas definições para interromper a procura automática. Use **Verificar atualizações…** nas definições ou clique com o botão direito no ícone. Na versão 2.29 ou anterior, [transfira o instalador](https://github.com/NeverStock/Boreal/releases/latest) manualmente uma vez.

1. Veja as versões, o tamanho e as notas no idioma da publicação no GitHub. Escolha **Mais tarde** para adiar ou **Ver no GitHub** para ver detalhes.
2. Clique em **Baixar**. O Boreal compara o tamanho e o SHA-256 do DMG com os dados do GitHub. A verificação confirma a integridade sem identificar o editor. Leia as [notas de segurança](../SECURITY.md#release-checks).
3. Se confiar na versão, clique em **Abrir instalador**. O Boreal verifica novamente a imagem e pede ao macOS para abrir o instalador. Mantenha o Gatekeeper ativo. Pare se surgirem avisos de danos ou software malicioso.
4. Se controlar as ventoinhas, siga primeiro as [instruções de atualização protegida](../CONTROL.md#set-up-from-the-disk-image) e confirme que o macOS retomou o controlo. Saia com **⌘Q** antes de escolher **Atualizar Boreal**. Os ficheiros protegidos exigem autorização de administrador. Reabra o Boreal, feche o instalador e ejete a imagem.

## Atualizar ou remover o Boreal

Guarde um DMG de confiança. Estes passos aplicam-se a **Monitorização** em `~/Applications`. Para uma instalação protegida, consulte o [guia de recuperação](../CONTROL.md).

- Saia do Boreal, [verifique o novo DMG](../SECURITY.md), abra **Boreal Installer** e escolha **Atualizar Boreal**. A versão anterior fica em `~/Applications/.Boreal.previous`. Mova a cópia antes da próxima atualização.
- Saia do Boreal e escolha **Ações** → **Reverter atualização** no instalador. A versão atual passa a ser a cópia de segurança.
- Desative **Abrir ao iniciar sessão**, saia do Boreal e escolha **Ações** → **Remover Boreal…**. As preferências e cópias de segurança mantêm-se.

## Comunicar a compatibilidade

Abra [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Os relatórios de Macs sem ventoinhas e de Macs Intel são especialmente úteis. Siga o [guia](../COMPATIBILITY.md#share-a-result) e omita números de série, nomes de utilizador e dados pessoais.

[Voltar ao Boreal](../README.md) | [Notas da versão](../CHANGELOG.md) | [Comunicar uma vulnerabilidade](../SECURITY.md#reporting)
