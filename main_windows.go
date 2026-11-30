package main

import (
 "bufio"
 "bytes"
 "compress/gzip"
 "context"
 _ "embed"
 "encoding/base64"
 "encoding/binary"
 "fmt"
 "os"
 "os/exec"
 "path/filepath"
 "strings"
 "syscall"
 "time"
 "unicode/utf16"
 "unsafe"
)

//go:embed diagnosi.ps1
var script string

//go:embed interfaccia.ps1
var interfaceScript string

func main() {
 if len(os.Args) == 1 || os.Args[1] == "--test-gui" {
  test := len(os.Args) > 1
  if err := openInterface(test); err != nil {
   if test {
    fmt.Fprintln(os.Stderr, err)
    os.Exit(1)
   }
   message, _ := syscall.UTF16PtrFromString("Impossibile aprire DiagnosiPC. Verifica che Windows PowerShell sia disponibile.")
   title, _ := syscall.UTF16PtrFromString("DiagnosiPC")
   syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(message)), uintptr(unsafe.Pointer(title)), 0x10)
  }
  return
 }
 runConsole()
}

func openInterface(test bool) error {
 shell, err := powerShellPath()
 if err != nil { return err }
 exe, err := os.Executable()
 if err != nil { return err }
 var payload bytes.Buffer
 compressor := gzip.NewWriter(&payload)
 if _, err := compressor.Write([]byte(interfaceScript)); err != nil { return err }
 if err := compressor.Close(); err != nil { return err }
 source := "$ErrorActionPreference='Stop'; $m=[IO.MemoryStream]::new([Convert]::FromBase64String($env:DIAGNOSIPC_GUI)); $z=[IO.Compression.GZipStream]::new($m,[IO.Compression.CompressionMode]::Decompress); $r=[IO.StreamReader]::new($z); try { & ([scriptblock]::Create($r.ReadToEnd())) } finally { $r.Dispose() }"
 command := exec.Command(shell, "-NoLogo", "-NoProfile", "-NonInteractive", "-STA", "-EncodedCommand", encodeCommand(source))
 // CREATE_NO_WINDOW prevents a console without hiding the WinForms window.
 const createNoWindow = 0x08000000
 command.SysProcAttr = &syscall.SysProcAttr{CreationFlags: createNoWindow}
 mode := "0"
 if test { mode = "1" }
 command.Env = append(os.Environ(),
  "DIAGNOSIPC_CARTELLA="+filepath.Dir(exe),
  "DIAGNOSIPC_GUI="+base64.StdEncoding.EncodeToString(payload.Bytes()),
  "DIAGNOSIPC_SCANSIONE="+base64.StdEncoding.EncodeToString([]byte(script)),
  "DIAGNOSIPC_TEST="+mode,
 )
 output, err := command.CombinedOutput()
 if err != nil { return fmt.Errorf("%w: %s", err, output) }
 return nil
}

func runConsole() {
 console := syscall.NewLazyDLL("kernel32.dll").NewProc("SetConsoleOutputCP")
 console.Call(65001)
 input := bufio.NewReader(os.Stdin)
 fmt.Println("DIAGNOSI PC USB 0.6")
 fmt.Print("Premi Invio per analizzare questo PC. ")
 if _, err := input.ReadString('\n'); err != nil {
  return
 }
 fmt.Println("Analisi in corso…")
 report, err := runPowerShell("")
 if err != nil {
  fmt.Printf("Analisi interrotta: %v. Il rapporto può essere parziale.\n", err)
 }
 if report != "" {
  fmt.Println(report)
  fmt.Print("Salvare il rapporto nella cartella del programma? [s/N] ")
  answer, _ := input.ReadString('\n')
  if strings.EqualFold(strings.TrimSpace(answer), "s") {
   exe, err := os.Executable()
   if err == nil {
    var file *os.File
    file, err = os.CreateTemp(filepath.Dir(exe), "DiagnosiPC-"+time.Now().Format("2006-01-02")+"-*.txt")
    if err == nil {
     _, err = file.WriteString(report)
     closeErr := file.Close()
     if err == nil { err = closeErr }
     if err == nil { fmt.Println("Salvato in", file.Name()) }
    }
   }
   if err != nil { fmt.Println("Salvataggio non riuscito:", err) }
  }
 }
 for {
  fmt.Println("\nAZIONI")
  fmt.Println("1  Verifica se il DNS risolve www.microsoft.com")
  fmt.Println("2  Svuota la cache DNS locale")
  fmt.Println("3  Apri le impostazioni di archiviazione")
  fmt.Println("4  Apri Windows Update")
  fmt.Println("5  Apri la cronologia affidabilità")
  fmt.Println("6  Apri le app di avvio")
  fmt.Println("0  Esci")
  fmt.Print("Scelta: ")
  answer, err := input.ReadString('\n')
  if err != nil {
   return
  }
  action := strings.TrimSpace(answer)
  switch action {
  case "0":
   return
  case "2":
   fmt.Print("Eliminare le risposte DNS memorizzate sul PC? [s/N] ")
   confirmation, err := input.ReadString('\n')
   if err != nil {
    return
   }
   if !strings.EqualFold(strings.TrimSpace(confirmation), "s") {
    continue
   }
  case "1", "3", "4", "5", "6":
  default:
   fmt.Println("Scegli un numero del menu.")
   continue
  }
  result, err := runPowerShell(action)
  if result != "" {
   fmt.Println(result)
  }
  if err != nil {
   fmt.Println("Azione non riuscita:", err)
  }
 }
}

func powerShellPath() (string, error) {
 var directory [260]uint16
 getDirectory := syscall.NewLazyDLL("kernel32.dll").NewProc("GetSystemDirectoryW")
 size, _, err := getDirectory.Call(uintptr(unsafe.Pointer(&directory[0])), uintptr(len(directory)))
 if size == 0 || size >= uintptr(len(directory)) {
  return "", fmt.Errorf("cartella di sistema non disponibile (%v)", err)
 }
 return filepath.Join(syscall.UTF16ToString(directory[:size]), "WindowsPowerShell", "v1.0", "powershell.exe"), nil
}

func encodeCommand(source string) string {
 utf16Script := utf16.Encode([]rune(source))
 encoded := make([]byte, 2*len(utf16Script))
 for i, unit := range utf16Script {
  binary.LittleEndian.PutUint16(encoded[2*i:], unit)
 }
 return base64.StdEncoding.EncodeToString(encoded)
}

func runPowerShell(action string) (string, error) {
 shell, err := powerShellPath()
 if err != nil { return "", err }
 source := "$azioneDiagnosi = '" + action + "'\n" + script
 ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
 defer cancel()
 command := exec.CommandContext(ctx, shell, "-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", encodeCommand(source))
 result, err := command.Output()
 if ctx.Err() != nil { err = ctx.Err() }
 return strings.TrimSpace(string(result)), err
}
