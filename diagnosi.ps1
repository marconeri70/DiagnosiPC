try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch [System.IO.IOException] { }
$ErrorActionPreference = 'Stop'

if ($azioneDiagnosi) {
    try {
        switch ($azioneDiagnosi) {
            '1' {
                $risposte = @(Resolve-DnsName -Name 'www.microsoft.com' -Type A -DnsOnly -NoHostsFile -QuickTimeout |
                    Where-Object { $_.Type -eq 'A' })
                if ($risposte.Count) {
                    Write-Output 'Risoluzione DNS riuscita. Per verificare Internet, prova anche ad aprire il sito nel browser.'
                } else {
                    Write-Output 'Nessun indirizzo IPv4 ricevuto per questo nome. Verifica se il problema riguarda anche altri siti.'
                }
            }
            '2' {
                Clear-DnsClientCache
                Write-Output 'Cache DNS svuotata. Ripeti il test DNS e riprova il sito che dava problemi.'
            }
            '3' { Start-Process 'ms-settings:storagesense' }
            '4' { Start-Process 'ms-settings:windowsupdate' }
            '5' { Start-Process -FilePath (Join-Path ([Environment]::SystemDirectory) 'perfmon.exe') -ArgumentList '/rel' }
            '6' { Start-Process 'ms-settings:startupapps' }
        }
    } catch {
        Write-Output "Azione non completata: $($_.Exception.Message)"
        if ($_.CategoryInfo.Category -eq 'PermissionDenied') {
            Write-Output 'Windows ha negato il permesso. Su un PC gestito, rivolgiti all''amministratore.'
        }
        exit 1
    }
    return
}

function SuggerimentoEvento($evento, $messaggio) {
    switch ("$($evento.ProviderName)/$($evento.Id)") {
        'Service Control Manager/7023' {
            if ($evento.Properties.Count -gt 0 -and [string]$evento.Properties[0].Value -match '^(cphs|Intel.*Content Protection HECI Service)$') {
                'Servizio grafico Intel: confronta l''orario con eventuali schermate nere. Usa il riepilogo del driver qui sopra per verificare eventuali aggiornamenti.'
            } else {
                'Servizio interrotto: parti dal nome e dall''errore nella descrizione. Confronta l''orario con il problema riscontrato.'
            }
        }
        'Microsoft-Windows-WindowsUpdateClient/20' {
            if ($messaggio -match '0x80073D02') {
                'Risorse in uso: chiudi la app indicata nel messaggio e riprova dal pulsante Aggiornamenti Microsoft Store.'
            } else {
                'Controlla il nome e il codice nel messaggio e apri Windows Update per vedere la cronologia.'
            }
        }
        'Microsoft-Windows-Security-SPP/8198' {
            'Tentativo di attivazione fallito. Verifica lo stato attuale con il pulsante Attivazione Windows.'
        }
        'Microsoft-Windows-TPM-WMI/1801' {
            'Certificati di avvio protetto da verificare. Controlla la modalità di avvio in Informazioni di sistema prima di valutare interventi sul firmware.'
        }
        'Microsoft-Windows-Kernel-Power/41' {
            'Windows ha rilevato un arresto inatteso. Per cercarne la causa, confronta gli eventi precedenti con la cronologia affidabilità (azione 5 nell''eseguibile).'
        }
    }
}

function Sezione($titolo, [scriptblock]$controllo) {
    Write-Output "`n=== $titolo ==="
    try { & $controllo }
    catch { Write-Output "Controllo incompleto o non disponibile. Tipo di errore: $($_.CategoryInfo.Category)." }
}

Write-Output "Diagnosi locale - $(Get-Date -Format 'dd/MM/yyyy HH:mm')"

Sezione 'Spazio sui dischi interni' {
    $dischi = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType = 3' -OperationTimeoutSec 8)
    if (!$dischi) { Write-Output 'Nessun disco interno rilevato.' }
    foreach ($disco in $dischi) {
        if (!$disco.Size) {
            Write-Output "$($disco.DeviceID) - capacità non disponibile."
            continue
        }
        $percentuale = 100.0 * $disco.FreeSpace / $disco.Size
        Write-Output ('{0} - {1:N1} GiB liberi su {2:N1} GiB ({3:N1}%)' -f $disco.DeviceID, ($disco.FreeSpace / 1GB), ($disco.Size / 1GB), $percentuale)
        if ($percentuale -lt 10) {
            Write-Output 'Spazio ridotto. Controlla Impostazioni > Sistema > Archiviazione per vedere cosa occupa più spazio.'
        }
    }
}

Sezione 'Programmi in avvio' {
    $avvio = @(Get-CimInstance Win32_StartupCommand -OperationTimeoutSec 8 | Select-Object -ExpandProperty Name | Sort-Object -Unique)
    if (!$avvio) { Write-Output 'Nessuna voce rilevata da questo controllo.' }
    else {
        Write-Output $avvio
        Write-Output 'Se il PC è lento all''avvio, apri Gestione attività > App di avvio e verifica l''impatto delle app che riconosci.'
    }
}

Sezione 'Sistema e driver grafici' {
    $pc = Get-CimInstance Win32_ComputerSystem -OperationTimeoutSec 8
    $scheda = Get-CimInstance Win32_BaseBoard -OperationTimeoutSec 8
    $sistema = Get-CimInstance Win32_OperatingSystem -OperationTimeoutSec 8
    "$($pc.Manufacturer) $($pc.Model) - $($sistema.Caption), build $($sistema.BuildNumber)"
    foreach ($base in $scheda) { "Scheda madre: $($base.Manufacturer) $($base.Product)" }
    "Ultimo avvio: $($sistema.LastBootUpTime.ToString('dd/MM/yyyy HH:mm:ss'))"
    'RAM libera al momento: {0:N1} GiB su {1:N1} GiB utilizzabili' -f ($sistema.FreePhysicalMemory / 1MB), ($sistema.TotalVisibleMemorySize / 1MB)
    $video = @(Get-CimInstance Win32_VideoController -OperationTimeoutSec 8)
    foreach ($gpu in $video) {
        "$($gpu.Name) - driver $($gpu.DriverVersion)"
    }
}

Sezione 'Eventi di Windows degli ultimi 7 giorni' {
    $inizio = (Get-Date).AddDays(-7)
    foreach ($registro in 'System', 'Application') {
        try {
            $eventi = @(Get-WinEvent -FilterHashtable @{LogName=$registro; Level=1,2; StartTime=$inizio} -MaxEvents 20)
            Write-Output "$registro - fino a 20 eventi più recenti"
            foreach ($evento in $eventi) {
                Write-Output ('{0:dd/MM HH:mm:ss} - {1} - ID {2}' -f $evento.TimeCreated, $evento.ProviderName, $evento.Id)
                try { $messaggio = $evento.FormatDescription() } catch { $messaggio = $null }
                if ($messaggio) {
                    Write-Output $messaggio.Trim()
                } else {
                    Write-Output 'Descrizione non disponibile.'
                }
                SuggerimentoEvento $evento $messaggio
                Write-Output ''

            }
        } catch {
            if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound,*') {
                Write-Output "$registro - nessun errore o evento critico nel periodo."
            } else {
                Write-Output "$registro - lettura non disponibile."
            }
        }
    }
    Write-Output 'Confronta gli orari con quelli dei blocchi. Per i dettagli cerca fonte e ID nel Visualizzatore eventi.'
}

Sezione 'Configurazione di rete' {
    $schede = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' -OperationTimeoutSec 8)
    $percorsi = @($schede | Where-Object { $_.DefaultIPGateway })
    if (!$percorsi) {
        Write-Output 'Nessuna scheda IP con gateway predefinito rilevata. Controlla Wi-Fi o cavo Ethernet.'
    } else {
        Write-Output "Schede IP con gateway predefinito: $($percorsi.Count)."
        if (!($percorsi | Where-Object { $_.DNSServerSearchOrder })) {
            Write-Output 'Nessun server DNS rilevato sulle schede con gateway. Controlla le impostazioni di rete.'
        }
    }
    Write-Output 'Questa verifica legge la configurazione locale. La raggiungibilità del router e di Internet resta da verificare.'
}
