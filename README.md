# DiagnosiPC USB

Prima versione per Windows 10 e 11, da avviare manualmente su un PC con Windows funzionante. Estrai lo ZIP USB e copia tutta la cartella sulla chiavetta. Apri Avvia-Diagnosi.cmd e segui le istruzioni. Se hai compilato l'eseguibile, puoi invece avviare quello adatto al tuo processore. Per salvare il rapporto accanto al programma rispondi **s**.

L'analisi controlla spazio libero, programmi in avvio, eventi critici ed errori degli ultimi sette giorni e configurazione IP. Mostra suggerimenti in italiano. Usa PowerShell di Windows per leggere i dati locali, senza installazione o invio di dati. Alcune configurazioni aziendali possono bloccare PowerShell o l'esecuzione da USB.

La scansione lavora in sola lettura, con salvataggio facoltativo. Verifica la configurazione di rete in locale. I rapporti possono contenere nomi di programmi ed eventi di sistema: trattali come dati del PC.

## Compilazione

Da una shell Linux con Go installato:

```sh
CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath -ldflags="-H=windowsgui" -o DiagnosiPC-x64.exe .
CGO_ENABLED=0 GOOS=windows GOARCH=arm64 go build -trimpath -ldflags="-H=windowsgui" -o DiagnosiPC-arm64.exe .
```

## Versione 0.2

L'eseguibile mostra versione dei driver grafici, ora dell'ultimo avvio, RAM disponibile e descrizione degli eventi di Windows. I suggerimenti per gli eventi 7023, Windows Update e arresti inattesi si basano sulla fonte e sul codice dell'evento.

Dopo la scansione l'eseguibile offre un menu per testare la risoluzione DNS, svuotare la cache DNS dopo conferma e aprire Archiviazione, Windows Update, Cronologia affidabilità e App di avvio. Il test DNS richiesto dal menu interroga il resolver configurato per www.microsoft.com. Lo script di avvio .cmd offre la scansione e il salvataggio del rapporto.

Su GitHub Actions apri l'ultima compilazione riuscita e scarica l'artifact DiagnosiPC-Windows.


## Versione 0.3

Apri l'eseguibile dalla chiavetta e premi **Analizza il PC** nella finestra. I pulsanti aprono le sezioni pertinenti di Windows, incluse Attivazione, aggiornamenti di Microsoft Store, Gestione dispositivi e Cronologia affidabilità. Test DNS e pulizia della cache DNS riportano l'esito nella finestra. La riparazione dei file di sistema avvia DISM e SFC dopo conferma e autorizzazione amministrativa. Segui l'esito nella finestra della riparazione. Il rapporto si salva su richiesta, con la cartella dell'eseguibile come destinazione iniziale.

Per la modalità testuale usa `Avvia-Diagnosi.cmd` assieme a `diagnosi.ps1`. La versione 0.3.1 degli eseguibili è compilata come applicazione grafica.


## Versione 0.4

DiagnosiPC può avviare le scansioni rapida e completa di Microsoft Defender. Scegli il tipo di scansione, conferma e autorizza la richiesta di Windows. L'esito del comando compare in una finestra separata. Per verificare gli eventuali rilevamenti, apri **Protezione da virus e minacce** e seleziona **Cronologia protezione**. Le scansioni richiedono che Defender Antivirus sia disponibile e attivo.

## Versione 0.5

- Riepilogo con eventi raggruppati per origine e ID, ultimo orario e pulsante di verifica.
- Verifica di nuovo confronta l'elenco con l'ultimo controllo. L'istantanea dei riferimenti agli eventi resta nella cartella locale DiagnosiPC del profilo Windows, così il confronto funziona anche dopo il riavvio. Il rapporto completo si salva solo su richiesta.
- Esiti interventi mostra lo stato e l'output finale di DISM, SFC e Defender. Le operazioni chiedono conferma e autorizzazione amministrativa.
- Defender può controllare un file, una cartella o la radice di un'unità selezionata. I rilevamenti mostrati sono quelli segnalati da Defender nell'intervallo della scansione.
- Misura prestazioni rileva CPU, traffico del disco e RAM e mostra i processi più attivi in CPU. Gestione attività è disponibile dal menu.

## Versione 0.6

**Controlla componenti e driver** mostra l'inventario hardware e i dispositivi Plug and Play presenti, con stato e versione del driver quando disponibili. **Cerca aggiornamenti driver** interroga il servizio Windows Update configurato sul PC e mostra le offerte. **Apri aggiornamenti driver** apre Windows Update per selezionare e installare gli aggiornamenti. Su Windows 10 cerca **Visualizza aggiornamenti facoltativi → Aggiornamenti driver**. Per BIOS/UEFI e firmware consulta la pagina del produttore del modello esatto.
