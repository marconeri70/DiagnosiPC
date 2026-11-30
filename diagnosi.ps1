[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$ErrorActionPreference = 'Stop'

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
        Write-Output 'Se il PC è lento all’avvio, apri Gestione attività > App di avvio e verifica l’impatto delle app che riconosci.'
    }
}

Sezione 'Eventi di Windows degli ultimi 7 giorni' {
    $inizio = (Get-Date).AddDays(-7)
    foreach ($registro in 'System', 'Application') {
        try {
            $eventi = @(Get-WinEvent -FilterHashtable @{LogName=$registro; Level=1,2; StartTime=$inizio} -MaxEvents 20)
            Write-Output "$registro - fino a 20 eventi più recenti"
            foreach ($evento in $eventi) {
                Write-Output ('{0:dd/MM HH:mm} - {1} - ID {2}' -f $evento.TimeCreated, $evento.ProviderName, $evento.Id)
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
