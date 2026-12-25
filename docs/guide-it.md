# Guida a Boreal

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | **Italiano** | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Avviare il monitoraggio

1. Scarica il DMG e il file SHA-256 dall’[ultima versione](https://github.com/NeverStock/Boreal/releases/latest). [Verifica l’immagine](../SECURITY.md) prima di aprirla. Questa versione sperimentale è priva di firma Developer ID e autenticazione Apple. Lascia attivo Gatekeeper. Fermati se la fonte è dubbia, la somma non coincide o macOS segnala malware o danni.

   Per Boreal 2.30, salva entrambi i file nella cartella Download. Esegui questo comando in Terminale e verifica che appaia `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. Con macOS 13 o successivo, apri il DMG e fai doppio clic su **Boreal Installer**. L’installer usa la lingua del sistema. Fai clic sul globo per cambiarla. Seleziona **Monitoraggio** → **Installa Boreal** → **Apri Boreal**. Boreal si installa in `~/Applications` senza privilegi di amministratore. macOS controlla le ventole. Chiudi l’installer ed espelli l’immagine.

Fai clic sull’icona nella barra dei menu. Il grafico mostra le temperature di CPU e GPU nell’ultimo minuto. Sui Mac compatibili con chip Apple, **Potenza SoC** stima la potenza istantanea del chip in watt. Non misura il consumo dell’intero Mac o la scarica della batteria.

**0 RPM** indica una ventola ferma. Un trattino indica un dato mancante. I Mac senza ventole nascondono la sezione. Vedi i [sensori disponibili](../COMPATIBILITY.md#reading-the-display).

## Personalizzare la barra dei menu

Apri **Impostazioni** con l’ingranaggio o **⌘,**. In **Lingua** scegli **Sistema** o una lingua. In **Barra dei menu** seleziona una modalità.

- **Icona e valori** — Mostra l’icona e i valori attuali. Puoi nascondere separatamente la potenza del chip.
- **Solo icona** — Mostra l’icona senza numeri.
- **Nascondi tutto** — Nasconde la voce. Riapri Boreal da Applicazioni per vedere la finestra.

L’icona segue la ventola più veloce anche con il controllo di macOS. Si ferma se non rileva velocità positive. L’animazione si sospende con l’icona nascosta, lo schermo in stop o la riduzione del movimento attiva. Un avviso ha la precedenza se Boreal non può confermare il ritorno del controllo a macOS.

Chiudendo l’ultima finestra termina il processo dell’interfaccia. Il monitoraggio continua. Per uscire premi **⌘Q**.

## Il calore riduce le prestazioni del Mac?

Fai clic su **Limitazione termica** sotto il grafico per vedere lo stato termico di macOS, i limiti di velocità e tempo della CPU e il limite termico della GPU, se disponibili.

| Stato | Significato |
| --- | --- |
| **Non rilevata** | Nessun segnale attuale. Brevi rallentamenti o limiti su un solo core possono sfuggire. |
| **Misurazione…** | Boreal sta misurando il livello di riferimento. |
| **Attiva** | macOS segnala una pressione termica grave o critica che incide sulle prestazioni. |
| **Attiva (GPU)** | Il controller termico della GPU segnala un limite alle prestazioni. |
| **Calo di prestazioni** | Lo stesso gruppo di core sotto carico elevato passa più volte a livelli di prestazioni inferiori. |
| **Probabile (CPU)** | Il calo coincide con una maggiore pressione termica o persiste con la CPU calda. È una stima. |
| **Limite CPU confermato** | macOS limita la velocità o il tempo della CPU a meno del 100%. Può dipendere anche dalla gestione energetica. |
| **Nessun dato** | Lettura non disponibile. |

Su `Mac17,9` la funzione **CPU sotto carico** è sperimentale. Controlla ogni 4 secondi circa sotto carico, ogni 2 a temperature elevate e si sospende con carico basso. Verde indica nessun segnale, giallo un rallentamento, arancione una probabile limitazione e rosso un limite confermato. Pressione termica e limiti GPU hanno priorità nel riepilogo. La sola indicazione **Segnale limite CPU** non prova un calo.

Con un profilo ventole verificato e il Mac freddo, il grafico può mostrare due campioni insieme ogni 2 secondi. Conserva entrambi i punti. Controllo e diagnostica continuano a ogni ciclo. Aumenti di carico, avvisi e cambi di modalità compaiono subito. Il solo monitoraggio mantiene la cadenza normale.

Il controllo aggiuntivo della CPU funziona solo con la finestra visibile. La temperatura da sola non attiva l’indicatore. Vedi i [segnali](../COMPATIBILITY.md#throttling-signals).

## Controllo sperimentale delle ventole

**Monitoraggio e controllo ventole** è disponibile solo su MacBook Pro con M5 Pro identificato da `Mac17,9` in modalità arm64 nativa. Richiede un’installazione separata con privilegi di amministratore. Leggi prima la [guida alla configurazione e al ripristino](../CONTROL.md). Per l’uso normale e i rapporti di compatibilità scegli **Monitoraggio**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/it-dark.png">
    <img src="../images/guides/it-light.png" width="480" alt="Esempio simulato con soglia di 85 °C, avvio anticipato e ritorno a macOS a 77 °C">
  </picture>
</p>

Attiva **Raffreddamento automatico** e scegli 75, 80 o 85 °C in **Soglia principale**. Se il ritorno automatico è attivo, macOS riprende il controllo dopo 10 secondi alla temperatura di ritorno o al di sotto. Se il carico risale, il controllo può richiedere fino a 3 secondi in più. Con il ritorno automatico disattivato, il solo raffreddamento non basta. Per restituire il controllo, disattiva **Raffreddamento automatico** e verifica che sia subentrato macOS.

L’interruttore **Ritorno a macOS** attiva o disattiva il ritorno automatico. Fai clic sulla temperatura e inserisci un intero. Premi **Return** o cambia campo per salvare. **Esc** annulla. Un valore non valido ripristina il precedente. Con soglia a 85 °C puoi scegliere 55–84 °C a passi di 1 °C. Cambiando soglia si mantiene la differenza.

La [curva delle ventole](../images/guides/it-curve.png) usa la temperatura più alta tra CPU e GPU. Con soglia a 85 °C e ritorno a 77 °C, la modalità **Anticipata** può avviare il raffreddamento a 78 °C se il chip assorbe almeno 35 W per 3 secondi.

La curva regola le ventole. I limiti termici di fabbrica restano invariati. I picchi dipendono dal carico e dalla capacità di raffreddamento. Confronta temperature, prestazioni e giri nel [test di tre minuti su M5 Pro](benchmark.md).

## Cercare aggiornamenti

Dalla versione 2.30, Boreal cerca ogni giorno versioni stabili su GitHub mentre è in esecuzione. Per disattivare la ricerca automatica, disabilita **Cerca aggiornamenti ogni giorno** nelle impostazioni. Seleziona **Cerca aggiornamenti…** lì o con un clic destro sull’icona. Con la 2.29 o versioni precedenti, [scarica l’installer](https://github.com/NeverStock/Boreal/releases/latest) manualmente una volta.

1. Controlla versioni, dimensioni e note nella lingua della pubblicazione su GitHub. Seleziona **Più tardi** per rimandare o **Vedi su GitHub** per i dettagli.
2. Scegli **Scarica**. Boreal confronta dimensioni e SHA-256 del DMG con GitHub. La verifica conferma l’integrità del file senza identificare l’editore. Leggi le [note sulla sicurezza](../SECURITY.md#release-checks).
3. Se ti fidi della versione, fai clic su **Apri installer**. Boreal ricontrolla l’immagine e chiede a macOS di aprire l’installer. Lascia attivo Gatekeeper e fermati in caso di avvisi di malware o danni.
4. Se usi il controllo ventole, segui prima la [procedura protetta](../CONTROL.md#set-up-from-the-disk-image) e verifica che macOS controlli le ventole. Esci con **⌘Q** e scegli **Aggiorna Boreal**. I file protetti richiedono l’autorizzazione dell’amministratore. Riapri Boreal, chiudi l’installer ed espelli l’immagine.

## Aggiornare o rimuovere Boreal

Conserva un DMG attendibile. Questi passaggi valgono per **Monitoraggio** in `~/Applications`. Per installazioni protette segui la [guida al ripristino](../CONTROL.md).

- Esci da Boreal, [verifica il nuovo DMG](../SECURITY.md), apri **Boreal Installer** e scegli **Aggiorna Boreal**. L’app precedente viene salvata in `~/Applications/.Boreal.previous`. Spostala prima del prossimo aggiornamento.
- Esci e scegli **Azioni** → **Annulla aggiornamento** nell’installer. La versione corrente diventa la copia di riserva.
- Disattiva **Apri al login**, esci e scegli **Azioni** → **Rimuovi Boreal…**. Le preferenze e le copie di riserva restano disponibili.

## Segnalare la compatibilità

Apri [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Sono particolarmente utili i rapporti dei Mac senza ventole e dei Mac Intel. Segui la [guida](../COMPATIBILITY.md#share-a-result) e ometti numeri di serie, nomi utente e dati personali.

[Torna a Boreal](../README.md) | [Note di rilascio](../CHANGELOG.md) | [Segnala una vulnerabilità](../SECURITY.md#reporting)
