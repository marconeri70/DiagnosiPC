Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$codiceDiagnosi = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env:DIAGNOSIPC_SCANSIONE))

$form = [Windows.Forms.Form]::new()
$form.Text = 'DiagnosiPC USB 0.4'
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
$layout.Controls.Add($rapporto, 1, 1)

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
