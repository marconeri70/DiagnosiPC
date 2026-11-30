# DiagnosiPC USB

Prima versione per Windows 10 e 11, da avviare manualmente su un PC con Windows funzionante. Estrai lo ZIP USB e copia tutta la cartella sulla chiavetta. Apri Avvia-Diagnosi.cmd e segui le istruzioni. Se hai compilato l'eseguibile, puoi invece avviare quello adatto al tuo processore. Per salvare il rapporto accanto al programma rispondi **s**.

L'analisi controlla spazio libero, programmi in avvio, eventi critici ed errori degli ultimi sette giorni e configurazione IP. Mostra suggerimenti in italiano. Usa PowerShell di Windows per leggere i dati locali, senza installazione o invio di dati. Alcune configurazioni aziendali possono bloccare PowerShell o l'esecuzione da USB.

La versione 0.1 lavora in sola lettura, con salvataggio facoltativo. Verifica la configurazione di rete in locale. I rapporti possono contenere nomi di programmi ed eventi di sistema: trattali come dati del PC.

## Compilazione

Da una shell Linux con Go installato:

```sh
CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath -o DiagnosiPC-x64.exe .
CGO_ENABLED=0 GOOS=windows GOARCH=arm64 go build -trimpath -o DiagnosiPC-arm64.exe .
```
