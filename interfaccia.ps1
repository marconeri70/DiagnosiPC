Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$codiceDiagnosi = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env:DIAGNOSIPC_SCANSIONE))

$form = [Windows.Forms.Form]::new()
$form.Text = 'DiagnosiPC USB 0.5'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = [Drawing.Size]::new(1040, 680)
$form.MinimumSize = [Drawing.Size]::new(780, 500)
$form.Font = [Drawing.Font]::new('Segoe UI', 10)
$form.BackColor = [Drawing.Color]::FromArgb(240, 244, 250)

$layout = [Windows.Forms.TableLayoutPanel]::new()
$layout.Dock = 'Fill'
$layout.Padding = [Windows.Forms.Padding]::new(14)
$layout.ColumnCount = 2
$layout.RowCount = 3
[void]$layout.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Absolute, 290))
[void]$layout.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent, 100))
[void]$layout.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute, 46))
[void]$layout.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Percent, 100))
[void]$layout.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute, 30))
$form.Controls.Add($layout)

$titolo = [Windows.Forms.Label]::new()
$titolo.Text = 'Diagnosi e riparazione del PC'
$titolo.Font = [Drawing.Font]::new('Segoe UI', [single]17, [Drawing.FontStyle]::Bold)
$titolo.Dock = 'Fill'
$layout.Controls.Add($titolo, 0, 0)
$layout.SetColumnSpan($titolo, 2)

$azioni = [Windows.Forms.FlowLayoutPanel]::new()
$azioni.Dock = 'Fill'
$azioni.FlowDirection = 'TopDown'
$azioni.WrapContents = $false
$azioni.AutoScroll = $true
$layout.Controls.Add($azioni, 0, 1)

$rapporto = [Windows.Forms.RichTextBox]::new()
$rapporto.Dock = 'Fill'
$rapporto.ReadOnly = $true
$rapporto.DetectUrls = $false
$rapporto.BackColor = [Drawing.Color]::White
$rapporto.Text = 'Premi «Analizza il PC». Qui vedrai i controlli e le azioni consigliate.'
$schede = [Windows.Forms.TabControl]::new()
$schede.Dock = 'Fill'
$riepilogo = [Windows.Forms.TabPage]::new('Riepilogo')
$dettagli = [Windows.Forms.TabPage]::new('Rapporto completo')
$esiti = [Windows.Forms.TabPage]::new('Esiti interventi')
$schede.TabPages.AddRange(@($riepilogo, $dettagli, $esiti))
$layout.Controls.Add($schede, 1, 1)
$dettagli.Controls.Add($rapporto)
$risultati = [Windows.Forms.TextBox]::new()
$risultati.Multiline = $true
$risultati.ReadOnly = $true
$risultati.ScrollBars = 'Vertical'
$risultati.Dock = 'Fill'
$esiti.Controls.Add($risultati)

$elenco = [Windows.Forms.ListBox]::new()
$elenco.Dock = 'Fill'
$elenco.HorizontalScrollbar = $true
$riepilogo.Controls.Add($elenco)
$apriVerifica = [Windows.Forms.Button]::new()
$apriVerifica.Text = 'Apri la verifica selezionata'
$apriVerifica.Dock = 'Bottom'
$apriVerifica.Height = 38
$apriVerifica.Enabled = $false
$riepilogo.Controls.Add($apriVerifica)
$riepilogo.Controls.SetChildIndex($apriVerifica, 0)
$indicatori = @{ Elementi = @() }
$elenco.Items.Add('Premi Analizza il PC per vedere il riepilogo.') | Out-Null
$elenco.Add_SelectedIndexChanged({
    $apriVerifica.Enabled = $elenco.SelectedIndex -ge 0 -and $elenco.SelectedIndex -lt $indicatori.Elementi.Count -and [bool]$indicatori.Elementi[$elenco.SelectedIndex].Azione
})
$apriVerifica.Add_Click({
    $azione = $indicatori.Elementi[$elenco.SelectedIndex].Azione
    try { if ($azione) { & $azione } }
    catch { $stato.Text = "Verifica non aperta. $($_.Exception.Message)" }
})

$stato = [Windows.Forms.Label]::new()
$stato.Text = 'Pronto'
$stato.Dock = 'Fill'
$stato.TextAlign = 'MiddleLeft'
$layout.Controls.Add($stato, 0, 2)
$layout.SetColumnSpan($stato, 2)

function Pulsante([string]$testo, [scriptblock]$azione) {
    $tasto = [Windows.Forms.Button]::new()
    $tasto.Text = $testo
    $tasto.Width = 255
    $tasto.Height = 34
    $tasto.Add_Click($azione)
    $azioni.Controls.Add($tasto)
    return $tasto
}

function Conferma([string]$testo) {
    return [Windows.Forms.MessageBox]::Show($form, $testo, 'Conferma azione', 'YesNo', 'Question', 'Button2') -eq 'Yes'
}

function ApriImpostazioni([string]$uri) {
    try {
        Start-Process -FilePath $uri -ErrorAction Stop
        $stato.Text = 'Richiesta di apertura inviata a Windows.'
    } catch { $stato.Text = "Apertura non riuscita. $($_.Exception.Message)" }
}

function AggiornaRiepilogo([string]$testo) {
    $eventi = @(
        foreach ($riga in $testo -split '\r?\n') {
            if ($riga -match '^(\d\d/\d\d \d\d:\d\d:\d\d) - (.+) - ID (\d+)
$timer.Interval = 200
$lavoro = @{ Motore = $null; Esito = $null; Scansione = $false; Avvio = $null; Arresto = $null }

function EseguiControllo([string]$modalita, [string]$descrizione) {
    $stato.Text = $descrizione
    $azioni.Enabled = $false
    $lavoro.Scansione = $modalita -eq ''
    $lavoro.Avvio = [DateTime]::UtcNow
    $lavoro.Arresto = $null
    $lavoro.Motore = [PowerShell]::Create()
    try {
        $prefisso = ('$azioneDiagnosi = ''{0}''' -f $modalita) + [Environment]::NewLine
        $scriptDaEseguire = if ($modalita -eq 'prestazioni') { $scriptPrestazioni } else { $prefisso + $codiceDiagnosi }
        [void]$lavoro.Motore.AddScript($scriptDaEseguire)
        $lavoro.Esito = $lavoro.Motore.BeginInvoke()
        $timer.Start()
    } catch {
        $lavoro.Motore.Dispose()
        $azioni.Enabled = $true
        $stato.Text = "Impossibile avviare il controllo. $($_.Exception.Message)"
    }
}

$timer.Add_Tick({
    if (!$lavoro.Esito.IsCompleted) {
        if (!$lavoro.Arresto -and ([DateTime]::UtcNow - $lavoro.Avvio).TotalSeconds -gt 90) {
            $stato.Text = 'Tempo di attesa superato. Arresto del controllo in corso…'
            $lavoro.Arresto = $lavoro.Motore.BeginStop($null, $null)
        }
        return
    }
    $timer.Stop()
    try {
        $righe = $lavoro.Motore.EndInvoke($lavoro.Esito)
        $testo = ($righe | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
        if ($lavoro.Scansione) {
            $rapporto.Text = $testo
            AggiornaRiepilogo $testo
            $schede.SelectedTab = $riepilogo
            $salva.Enabled = [bool]($testo -or $risultati.Text)
        } else {
            $rapporto.AppendText(([Environment]::NewLine * 2) + '=== Azione eseguita ===' + [Environment]::NewLine + $testo)
            $rapporto.ScrollToCaret()
            $schede.SelectedTab = $dettagli
            $salva.Enabled = $true
        }
        $stato.Text = if ($lavoro.Motore.HadErrors -or $testo -like '*Azione non completata:*') { 'Controlla il messaggio nel rapporto.' } else { 'Operazione terminata.' }
    } catch {
        $stato.Text = "Controllo interrotto. $($_.Exception.Message)"
    } finally {
        $lavoro.Motore.Dispose()
        $azioni.Enabled = $true
    }
})

$analizza = Pulsante 'Analizza il PC' { EseguiControllo '' 'Analisi in corso…' }
$salva = Pulsante 'Salva rapporto…' {
    $dialogo = [Windows.Forms.SaveFileDialog]::new()
    try {
        $dialogo.Filter = 'Rapporto di testo (*.txt)|*.txt'
        $dialogo.InitialDirectory = $env:DIAGNOSIPC_CARTELLA
        $dialogo.FileName = 'DiagnosiPC-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt'
        if ($dialogo.ShowDialog($form) -eq 'OK') {
            [IO.File]::WriteAllText($dialogo.FileName, $rapporto.Text + [Environment]::NewLine + $risultati.Text)
            $stato.Text = "Rapporto salvato in $($dialogo.FileName)"
        }
    } catch { $stato.Text = "Salvataggio non riuscito. $($_.Exception.Message)" }
    finally { $dialogo.Dispose() }
}
$salva.Enabled = $false
[void](Pulsante 'Verifica di nuovo' { EseguiControllo '' 'Confronto con il controllo precedente…' })
[void](Pulsante 'Misura prestazioni' { EseguiControllo 'prestazioni' 'Misurazione di CPU, memoria e dischi…' })
[void](Pulsante 'Gestione attività' { Start-Process (Join-Path ([Environment]::SystemDirectory) 'Taskmgr.exe') })
[void](Pulsante 'Attivazione Windows' { ApriImpostazioni 'ms-settings:activation' })
[void](Pulsante 'Windows Update' { ApriImpostazioni 'ms-settings:windowsupdate' })
[void](Pulsante 'Aggiornamenti Microsoft Store' { ApriImpostazioni 'ms-windows-store://downloadsandupdates' })
[void](Pulsante 'Archiviazione e file temporanei' { ApriImpostazioni 'ms-settings:storagesense' })
[void](Pulsante 'App di avvio' { ApriImpostazioni 'ms-settings:startupapps' })
[void](Pulsante 'Gestione dispositivi' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'mmc.exe') -ArgumentList 'devmgmt.msc' -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Informazioni di sistema' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'msinfo32.exe') -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Cronologia affidabilità' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'perfmon.exe') -ArgumentList '/rel' -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Test DNS' { EseguiControllo '1' 'Verifica DNS in corso…' })
[void](Pulsante 'Svuota cache DNS…' {
    if (Conferma 'Eliminare le risposte DNS temporanee memorizzate da Windows?') {
        EseguiControllo '2' 'Pulizia della cache DNS in corso…'
    }
})
$intervento = @{ Processo = $null; Pipe = $null; Connessione = $null; Lettore = $null; Lettura = $null }
$timerIntervento = [Windows.Forms.Timer]::new()
$timerIntervento.Interval = 250

function MostraEsito([string]$testo) {
    $risultati.AppendText((Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + [Environment]::NewLine + $testo + ([Environment]::NewLine * 2))
    $salva.Enabled = $true
    $schede.SelectedTab = $esiti
}

$timerIntervento.Add_Tick({
    try {
        if (!$intervento.Lettura -and $intervento.Connessione.IsCompleted) {
            $intervento.Pipe.EndWaitForConnection($intervento.Connessione)
            $intervento.Lettore = [IO.StreamReader]::new($intervento.Pipe)
            $intervento.Lettura = $intervento.Lettore.ReadToEndAsync()
        }
        if (!$intervento.Processo.HasExited -or ($intervento.Lettura -and !$intervento.Lettura.IsCompleted)) { return }
        if ($intervento.Lettura) {
            $esito = $intervento.Lettura.GetAwaiter().GetResult()
            if ($esito) { MostraEsito $esito }
            else { MostraEsito "Nessun esito ricevuto. Codice processo: $($intervento.Processo.ExitCode)." }
        } else {
            MostraEsito "Nessun esito ricevuto da Windows. Codice processo: $($intervento.Processo.ExitCode)."
        }
    } catch { MostraEsito "Lettura non riuscita. $($_.Exception.Message)" }
    $timerIntervento.Stop()
    $intervento.Lettura = $null
    if ($intervento.Lettore) { $intervento.Lettore.Dispose(); $intervento.Lettore = $null }
    $intervento.Pipe.Dispose()
    $intervento.Processo.Dispose()
    $intervento.Processo = $null
    $stato.Text = 'Intervento terminato. Leggi il risultato nella scheda Esiti interventi.'
})

$templateIntervento = @'
$ProgressPreference = 'SilentlyContinue'
$ErrorActionPreference = 'Stop'
try {
    $esito = & { __OPERAZIONE__ } | Out-String -Width 240
} catch {
    $esito = "Errore: $($_.Exception.Message)"
}
$client = [IO.Pipes.NamedPipeClientStream]::new('.', '__CANALE__', [IO.Pipes.PipeDirection]::Out)
try {
    $client.Connect(3000)
    $writer = [IO.StreamWriter]::new($client)
    try { $writer.Write($esito.Substring(0, [Math]::Min($esito.Length, 3500))) }
    finally { $writer.Dispose() }
} finally { $client.Dispose() }
'@

function AvviaIntervento([string]$titolo, [string]$codiceOperazione, [string]$domanda) {
    if ($intervento.Processo) {
        $stato.Text = 'Attendi la conclusione dell''intervento già avviato.'
        return
    }
    $prova = $env:DIAGNOSIPC_TEST -eq '1'
    if (!$prova -and !(Conferma $domanda)) { return }
    $canale = 'DiagnosiPC-' + [guid]::NewGuid().ToString('N')
    $comando = $templateIntervento.Replace('__CANALE__', $canale).Replace('__OPERAZIONE__', $codiceOperazione)
    $codice = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($comando))
    try {
        $intervento.Pipe = [IO.Pipes.NamedPipeServerStream]::new($canale, [IO.Pipes.PipeDirection]::In, 1, [IO.Pipes.PipeTransmissionMode]::Byte, [IO.Pipes.PipeOptions]::Asynchronous)
        $intervento.Connessione = $intervento.Pipe.BeginWaitForConnection($null, $null)
        $shell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell/v1.0/powershell.exe'
        $opzioni = @{
            FilePath = $shell
            WindowStyle = 'Hidden'
            ArgumentList = @('-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', $codice)
            PassThru = $true
            ErrorAction = 'Stop'
        }
        if (!$prova) { $opzioni.Verb = 'RunAs' }
        $intervento.Processo = Start-Process @opzioni
        $timerIntervento.Start()
        MostraEsito "$titolo — in corso. L’operazione può durare diversi minuti."
        $stato.Text = "$titolo in corso…"
    } catch {
        if ($intervento.Pipe) { $intervento.Pipe.Dispose(); $intervento.Pipe = $null }
        MostraEsito "Intervento non avviato. $($_.Exception.Message)"
        $stato.Text = 'Intervento non avviato.'
    }
}

$scriptRiparazione = @'
$dism = & (Join-Path ([Environment]::SystemDirectory) 'Dism.exe') /Online /Cleanup-Image /RestoreHealth
$codiceDism = $LASTEXITCODE
"DISM — codice di uscita $codiceDism"
$dism | Where-Object { $_ -and $_ -notmatch '^\s*\[' } | Select-Object -Last 6
if ($codiceDism -eq 0) {
    $sfc = & (Join-Path ([Environment]::SystemDirectory) 'sfc.exe') /scannow
    $codiceSfc = $LASTEXITCODE
    "SFC — codice di uscita $codiceSfc"
    ($sfc -join [Environment]::NewLine).Replace([string][char]0, '') -split '\r?\n' |
        Where-Object { $_ -and $_ -notmatch '^\s*(Verification|Verifica)\s+\d' } | Select-Object -Last 10
} else {
    'SFC non avviato. Leggi il messaggio restituito da DISM.'
}
'@

$scriptScansioneDefender = @'
param([ValidateSet('QuickScan', 'FullScan', 'CustomScan')][string]$Tipo, [string]$PercorsoCodificato)
if (!(Get-MpComputerStatus).AntivirusEnabled) {
    throw 'Microsoft Defender Antivirus risulta inattivo. Verifica il provider in Sicurezza di Windows.'
}
$inizio = Get-Date
if ($Tipo -eq 'CustomScan') {
    $percorso = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($PercorsoCodificato))
    if (!(Test-Path -LiteralPath $percorso)) { throw 'Il percorso selezionato non è accessibile.' }
    Start-MpScan -ScanType CustomScan -ScanPath $percorso -ErrorAction Stop
} else {
    Start-MpScan -ScanType $Tipo -ErrorAction Stop
}
"Defender ha concluso il comando di scansione ($Tipo)."
try {
    $rilevamenti = @(Get-MpThreatDetection -ErrorAction Stop | Where-Object { $_.InitialDetectionTime -ge $inizio } | Select-Object -First 8)
    if ($rilevamenti.Count) {
        $minacce = @(Get-MpThreat -ErrorAction SilentlyContinue)
        foreach ($rilevamento in $rilevamenti) {
            $minaccia = $minacce | Where-Object { $_.ThreatID -eq $rilevamento.ThreatID } | Select-Object -First 1
            "Rilevamento Defender dalle $inizio — ID $($rilevamento.ThreatID) $($minaccia.ThreatName)"
        }
    } else {
        'Defender non riporta nuovi rilevamenti dall''ora di avvio del controllo.'
    }
} catch { 'Impossibile leggere i rilevamenti da questa finestra.' }
'Per il dettaglio, apri Protezione da virus e minacce → Cronologia protezione.'
'@

function AvviaDefender([ValidateSet('QuickScan', 'FullScan', 'CustomScan')][string]$tipo, [string]$percorso = '') {
    $codificato = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($percorso))
    $comando = ('& {{ {0} }} -Tipo {1} -PercorsoCodificato ''{2}''' -f $scriptScansioneDefender, $tipo, $codificato)
    $domanda = switch ($tipo) {
        'QuickScan' { 'Avviare la scansione rapida con Microsoft Defender?' }
        'FullScan' { 'Avviare la scansione completa con Microsoft Defender? Può richiedere molto tempo.' }
        'CustomScan' { "Scansionare con Microsoft Defender il percorso selezionato?$([Environment]::NewLine)$percorso" }
    }
    AvviaIntervento 'Microsoft Defender' $comando $domanda
}

[void](Pulsante 'Ripara file di Windows…' {
    AvviaIntervento 'Riparazione di Windows' $scriptRiparazione 'Avviare DISM e SFC come amministratore? Windows potrebbe scaricare componenti.'
})
[void](Pulsante 'Antivirus: scansione rapida…' { AvviaDefender 'QuickScan' })
[void](Pulsante 'Antivirus: scansione completa…' { AvviaDefender 'FullScan' })
[void](Pulsante 'Antivirus: scansiona file…' {
    $dialogo = [Windows.Forms.OpenFileDialog]::new()
    try {
        $dialogo.Title = 'Scegli il file da controllare'
        $dialogo.InitialDirectory = $env:DIAGNOSIPC_CARTELLA
        if ($dialogo.ShowDialog($form) -eq 'OK') { AvviaDefender 'CustomScan' $dialogo.FileName }
    } finally { $dialogo.Dispose() }
})
[void](Pulsante 'Antivirus: scansiona cartella…' {
    $dialogo = [Windows.Forms.FolderBrowserDialog]::new()
    try {
        $dialogo.ShowNewFolderButton = $false
        $dialogo.SelectedPath = $env:DIAGNOSIPC_CARTELLA
        if ($dialogo.ShowDialog($form) -eq 'OK') { AvviaDefender 'CustomScan' $dialogo.SelectedPath }
    } finally { $dialogo.Dispose() }
})
[void](Pulsante 'Protezione da virus e minacce' { ApriImpostazioni 'windowsdefender://threat/' })

$form.Add_FormClosing({
    param($sender, $e)
    if ($timer.Enabled -or $timerIntervento.Enabled) {
        $e.Cancel = $true
        $stato.Text = 'Attendi la fine del controllo prima di chiudere.'
    }
})
$form.AcceptButton = $analizza
if ($env:DIAGNOSIPC_TEST -eq '1') {
    if ($azioni.Controls.Count -ne 21) { throw 'Pulsanti mancanti.' }
    foreach ($tipo in 'QuickScan', 'FullScan', 'CustomScan') {
        $operazione = ('& {{ {0} }} -Tipo {1} -PercorsoCodificato ''''' -f $scriptScansioneDefender, $tipo)
        [void][scriptblock]::Create($templateIntervento.Replace('__OPERAZIONE__', $operazione))
    }
    [void][scriptblock]::Create($templateIntervento.Replace('__OPERAZIONE__', $scriptRiparazione))
    [void][scriptblock]::Create($scriptPrestazioni)
    $form.Show()
    [Windows.Forms.Application]::DoEvents()
    if (!$form.Visible -or !$form.IsHandleCreated -or $form.WindowState -eq 'Minimized') {
        throw 'La finestra non è visibile.'
    }
    $analizza.PerformClick()
    $attesa = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.Enabled -and $attesa.Elapsed.TotalSeconds -lt 105) {
        [Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 30
    }
    if (!$salva.Enabled -or $rapporto.Text -notmatch 'Diagnosi locale') { throw "Scansione grafica non riuscita. $($stato.Text)" }
    if ($schede.SelectedTab -ne $riepilogo -or !$elenco.Items.Count) { throw 'Riepilogo non disponibile.' }
    AvviaIntervento 'Verifica canale' "'ESITO_PROVA_DIAGNOSIPC'" ''
    $attesa.Restart()
    while ($timerIntervento.Enabled -and $attesa.Elapsed.TotalSeconds -lt 15) {
        [Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 30
    }
    if ($risultati.Text -notmatch 'ESITO_PROVA_DIAGNOSIPC') { throw "Canale esiti non funzionante. $($risultati.Text)" }
} else {
    [void]$form.ShowDialog()
}
$timerIntervento.Dispose()
$timer.Dispose()
$form.Dispose()
) {
                [pscustomobject]@{ Chiave = $riga; Ora = $Matches[1]; Fonte = $Matches[2]; Id = $Matches[3] }
            }
        }
    )
    $precedenti = $null
    try {
        $cartella = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'DiagnosiPC'
        $file = Join-Path $cartella 'ultimi-eventi.json'
        if ([IO.File]::Exists($file)) { $precedenti = ConvertFrom-Json ([IO.File]::ReadAllText($file)) }
        if ($env:DIAGNOSIPC_TEST -ne '1' -and $testo -match 'System - ' -and $testo -match 'Application - ' -and $testo -notmatch 'lettura non disponibile') {
            [void][IO.Directory]::CreateDirectory($cartella)
            $istantanea = @{ Data = (Get-Date -Format 'dd/MM/yyyy HH:mm:ss'); Eventi = @($eventi | ForEach-Object Chiave) }
            [IO.File]::WriteAllText($file, (ConvertTo-Json $istantanea -Compress))
        }
    } catch { $stato.Text = 'Confronto salvato non disponibile.' }
    $perNome = @{
        'Microsoft-Windows-Security-SPP/8198' = @{ Titolo = 'Attivazione Windows da verificare'; Azione = { ApriImpostazioni 'ms-settings:activation' } }
        'Microsoft-Windows-WindowsUpdateClient/20' = @{ Titolo = 'Aggiornamento da verificare'; Azione = { ApriImpostazioni 'ms-settings:windowsupdate' } }
        'Microsoft-Windows-TPM-WMI/1801' = @{ Titolo = 'Certificati di avvio protetto'; Azione = { Start-Process (Join-Path ([Environment]::SystemDirectory) 'msinfo32.exe') } }
        'Service Control Manager/7023' = @{ Titolo = 'Interruzione di un servizio'; Azione = { Start-Process (Join-Path ([Environment]::SystemDirectory) 'perfmon.exe') -ArgumentList '/rel' } }
    }
    $nuovi = @{}
    foreach ($riga in $eventi) {
        if ($precedenti -and $riga.Chiave -notin $precedenti.Eventi) { $nuovi[$riga.Chiave] = $true }
    }
    $elenco.Items.Clear()
    $indicatori.Elementi = @(
        foreach ($gruppo in ($eventi | Group-Object Fonte, Id)) {
            $ultimo = $gruppo.Group[0]
            $regola = $perNome["$($ultimo.Fonte)/$($ultimo.Id)"]
            $titolo = if ($regola) { $regola.Titolo } else { $ultimo.Fonte }
            $azione = if ($regola) { $regola.Azione } else { { $schede.SelectedTab = $dettagli } }
            $conteggio = @($gruppo.Group | Where-Object { $nuovi.ContainsKey($_.Chiave) }).Count
            [pscustomobject]@{ Testo = "$titolo | ID $($ultimo.Id) | $($gruppo.Count) eventi | ultimo $($ultimo.Ora) | $conteggio nuovi"; Azione = $azione }
        }
    )
    foreach ($voce in $indicatori.Elementi) { [void]$elenco.Items.Add($voce.Testo) }
    if (!$indicatori.Elementi.Count) { [void]$elenco.Items.Add('Nessun evento elencato. Verifica il rapporto per i dettagli.') }
    if ($precedenti) {
        [void]$elenco.Items.Add("Confronto con $($precedenti.Data). Il riepilogo usa gli eventi presenti nei due rapporti.")
    } else {
        [void]$elenco.Items.Add('Primo controllo. La prossima scansione potrà confrontare gli eventi.')
    }
}

$scriptPrestazioni = @'
$ErrorActionPreference = 'Stop'
$campioni = @(foreach ($i in 1..3) {
    $cpu = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
    $disco = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'"
    $ram = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
    [pscustomobject]@{ CPU = $cpu.PercentProcessorTime; Disco = $disco.DiskBytesPersec; RAM = $ram.AvailableMBytes }
    if ($i -lt 3) { Start-Sleep -Seconds 1 }
})
'CPU media: {0:N1}%' -f ($campioni | Measure-Object CPU -Average).Average
'Traffico disco medio: {0:N1} MiB/s' -f (($campioni | Measure-Object Disco -Average).Average / 1MB)
'RAM disponibile media: {0:N0} MiB' -f ($campioni | Measure-Object RAM -Average).Average
' '
'Processi più attivi nell''ultimo campione (CPU: 100% equivale a un processore logico):'
$processi = @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process | Where-Object { $_.Name -notin 'Idle','_Total' })
$processi | Sort-Object PercentProcessorTime -Descending | Select-Object -First 6 | ForEach-Object {
    '{0} (PID {1}) — CPU {2}%, RAM privata residente {3:N0} MiB, I/O {4:N0} KiB/s' -f $_.Name, $_.IDProcess, $_.PercentProcessorTime, ($_.WorkingSetPrivate / 1MB), ($_.IODataBytesPersec / 1KB)
}
'Per esaminare più processi, apri Gestione attività.'
'@

$timer = [Windows.Forms.Timer]::new()
$timer.Interval = 200
$lavoro = @{ Motore = $null; Esito = $null; Scansione = $false; Avvio = $null; Arresto = $null }

function EseguiControllo([string]$modalita, [string]$descrizione) {
    $stato.Text = $descrizione
    $azioni.Enabled = $false
    $lavoro.Scansione = $modalita -eq ''
    $lavoro.Avvio = [DateTime]::UtcNow
    $lavoro.Arresto = $null
    $lavoro.Motore = [PowerShell]::Create()
    try {
        $prefisso = ('$azioneDiagnosi = ''{0}''' -f $modalita) + [Environment]::NewLine
        [void]$lavoro.Motore.AddScript($prefisso + $codiceDiagnosi)
        $lavoro.Esito = $lavoro.Motore.BeginInvoke()
        $timer.Start()
    } catch {
        $lavoro.Motore.Dispose()
        $azioni.Enabled = $true
        $stato.Text = "Impossibile avviare il controllo. $($_.Exception.Message)"
    }
}

$timer.Add_Tick({
    if (!$lavoro.Esito.IsCompleted) {
        if (!$lavoro.Arresto -and ([DateTime]::UtcNow - $lavoro.Avvio).TotalSeconds -gt 90) {
            $stato.Text = 'Tempo di attesa superato. Arresto del controllo in corso…'
            $lavoro.Arresto = $lavoro.Motore.BeginStop($null, $null)
        }
        return
    }
    $timer.Stop()
    try {
        $righe = $lavoro.Motore.EndInvoke($lavoro.Esito)
        $testo = ($righe | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
        if ($lavoro.Scansione) {
            $rapporto.Text = $testo
            $salva.Enabled = [bool]$testo
        } else {
            $rapporto.AppendText(([Environment]::NewLine * 2) + '=== Azione eseguita ===' + [Environment]::NewLine + $testo)
            $rapporto.ScrollToCaret()
            $salva.Enabled = $true
        }
        $stato.Text = if ($lavoro.Motore.HadErrors -or $testo -like '*Azione non completata:*') { 'Controlla il messaggio nel rapporto.' } else { 'Operazione terminata.' }
    } catch {
        $stato.Text = "Controllo interrotto. $($_.Exception.Message)"
    } finally {
        $lavoro.Motore.Dispose()
        $azioni.Enabled = $true
    }
})

$analizza = Pulsante 'Analizza il PC' { EseguiControllo '' 'Analisi in corso…' }
$salva = Pulsante 'Salva rapporto…' {
    $dialogo = [Windows.Forms.SaveFileDialog]::new()
    try {
        $dialogo.Filter = 'Rapporto di testo (*.txt)|*.txt'
        $dialogo.InitialDirectory = $env:DIAGNOSIPC_CARTELLA
        $dialogo.FileName = 'DiagnosiPC-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt'
        if ($dialogo.ShowDialog($form) -eq 'OK') {
            [IO.File]::WriteAllText($dialogo.FileName, $rapporto.Text)
            $stato.Text = "Rapporto salvato in $($dialogo.FileName)"
        }
    } catch { $stato.Text = "Salvataggio non riuscito. $($_.Exception.Message)" }
    finally { $dialogo.Dispose() }
}
$salva.Enabled = $false
[void](Pulsante 'Attivazione Windows' { ApriImpostazioni 'ms-settings:activation' })
[void](Pulsante 'Windows Update' { ApriImpostazioni 'ms-settings:windowsupdate' })
[void](Pulsante 'Aggiornamenti Microsoft Store' { ApriImpostazioni 'ms-windows-store://downloadsandupdates' })
[void](Pulsante 'Archiviazione e file temporanei' { ApriImpostazioni 'ms-settings:storagesense' })
[void](Pulsante 'App di avvio' { ApriImpostazioni 'ms-settings:startupapps' })
[void](Pulsante 'Gestione dispositivi' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'mmc.exe') -ArgumentList 'devmgmt.msc' -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Informazioni di sistema' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'msinfo32.exe') -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Cronologia affidabilità' {
    try { Start-Process (Join-Path ([Environment]::SystemDirectory) 'perfmon.exe') -ArgumentList '/rel' -ErrorAction Stop }
    catch { $stato.Text = $_.Exception.Message }
})
[void](Pulsante 'Test DNS' { EseguiControllo '1' 'Verifica DNS in corso…' })
[void](Pulsante 'Svuota cache DNS…' {
    if (Conferma 'Eliminare le risposte DNS temporanee memorizzate da Windows?') {
        EseguiControllo '2' 'Pulizia della cache DNS in corso…'
    }
})
[void](Pulsante 'Ripara file di Windows…' {
    if (!(Conferma 'Avviare DISM e poi SFC come amministratore? Windows potrebbe scaricare componenti e il controllo può durare diversi minuti.')) { return }
    $riparazione = @'
& (Join-Path ([Environment]::SystemDirectory) 'Dism.exe') /Online /Cleanup-Image /RestoreHealth
if ($LASTEXITCODE -eq 0) {
    & (Join-Path ([Environment]::SystemDirectory) 'sfc.exe') /scannow
    Write-Host "Codice di uscita SFC: $LASTEXITCODE. Leggi il risultato qui sopra."
} else {
    Write-Host "DISM si è concluso con codice $LASTEXITCODE. SFC non è stato avviato."
}
[void](Read-Host 'Premi Invio per chiudere')
'@
    $codice = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($riparazione))
    try {
        $shell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
        Start-Process -FilePath $shell -Verb RunAs -ArgumentList '-NoProfile', '-EncodedCommand', $codice -ErrorAction Stop
        $stato.Text = 'Riparazione avviata. Segui il risultato nella finestra di Windows.'
    } catch { $stato.Text = "Riparazione non avviata. $($_.Exception.Message)" }
})

$scriptScansioneDefender = @'
param([ValidateSet('QuickScan', 'FullScan')][string]$Tipo)
$ErrorActionPreference = 'Stop'
try {
    $statoPrima = Get-MpComputerStatus
    if (!$statoPrima.AntivirusEnabled) {
        throw 'Microsoft Defender Antivirus risulta inattivo. Apri Sicurezza di Windows per verificare il provider antivirus.'
    }
    $nome = if ($Tipo -eq 'QuickScan') { 'rapida' } else { 'completa' }
    Write-Host "Scansione $nome con Microsoft Defender."
    Write-Host 'Attendi. Per gli eventuali rilevamenti, consulta la Cronologia protezione in Sicurezza di Windows.'
    Start-MpScan -ScanType $Tipo -ErrorAction Stop
    $statoDopo = Get-MpComputerStatus
    $inizio = if ($Tipo -eq 'QuickScan') { $statoDopo.QuickScanStartTime } else { $statoDopo.FullScanStartTime }
    $fine = if ($Tipo -eq 'QuickScan') { $statoDopo.QuickScanEndTime } else { $statoDopo.FullScanEndTime }
    $finePrima = if ($Tipo -eq 'QuickScan') { $statoPrima.QuickScanEndTime } else { $statoPrima.FullScanEndTime }
    if ($fine -and $inizio -and $fine -ge $inizio -and $fine -ne $finePrima) {
        Write-Host "Defender indica che l'ultima scansione di questo tipo si è conclusa alle $fine."
    } else {
        Write-Host 'Richiesta accettata. Per verificare il completamento, apri Protezione da virus e minacce.'
    }
} catch {
    Write-Host "Impossibile eseguire o verificare la scansione. $($_.Exception.Message)"
}
[void](Read-Host 'Premi Invio per chiudere')
'@

$antivirus = @{ Processo = $null }
function AvviaDefender([ValidateSet('QuickScan', 'FullScan')][string]$tipo) {
    if ($antivirus.Processo) {
        if (!$antivirus.Processo.HasExited) {
            $stato.Text = 'La finestra della scansione antivirus è già aperta.'
            return
        }
        $antivirus.Processo.Dispose()
        $antivirus.Processo = $null
    }
    $domanda = if ($tipo -eq 'QuickScan') {
        'Avviare una scansione rapida con Microsoft Defender? Windows chiederà i permessi di amministratore.'
    } else {
        'Avviare una scansione completa con Microsoft Defender? Può richiedere molto tempo. Windows chiederà i permessi di amministratore.'
    }
    if (!(Conferma $domanda)) { return }
    $comando = ('& {{ {0} }} -Tipo {1}' -f $scriptScansioneDefender, $tipo)
    $codice = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($comando))
    try {
        $shell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell/v1.0/powershell.exe'
        $antivirus.Processo = Start-Process -FilePath $shell -Verb RunAs -ArgumentList '-NoProfile', '-EncodedCommand', $codice -PassThru -ErrorAction Stop
        $stato.Text = 'Controlla lo stato della scansione nella finestra della scansione antivirus.'
    } catch { $stato.Text = "Scansione antivirus non avviata. $($_.Exception.Message)" }
}

[void](Pulsante 'Antivirus: scansione rapida…' { AvviaDefender 'QuickScan' })
[void](Pulsante 'Antivirus: scansione completa…' { AvviaDefender 'FullScan' })
[void](Pulsante 'Protezione da virus e minacce' { ApriImpostazioni 'windowsdefender://threat/' })

$form.Add_FormClosing({
    param($sender, $e)
    if ($timer.Enabled) {
        $e.Cancel = $true
        $stato.Text = 'Attendi la fine del controllo prima di chiudere.'
    }
})
$form.AcceptButton = $analizza
if ($env:DIAGNOSIPC_TEST -eq '1') {
    if ($azioni.Controls.Count -ne 16) { throw 'Pulsanti mancanti.' }
    foreach ($tipo in 'QuickScan', 'FullScan') {
        [void][scriptblock]::Create(('& {{ {0} }} -Tipo {1}' -f $scriptScansioneDefender, $tipo))
    }
    $form.Show()
    [Windows.Forms.Application]::DoEvents()
    if (!$form.Visible -or !$form.IsHandleCreated -or $form.WindowState -eq 'Minimized') {
        throw 'La finestra non è visibile.'
    }
    $analizza.PerformClick()
    $attesa = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.Enabled -and $attesa.Elapsed.TotalSeconds -lt 105) {
        [Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 30
    }
    if (!$salva.Enabled -or $rapporto.Text -notmatch 'Diagnosi locale') { throw "Scansione grafica non riuscita. $($stato.Text)" }
} else {
    [void]$form.ShowDialog()
}
$timer.Dispose()
$form.Dispose()
