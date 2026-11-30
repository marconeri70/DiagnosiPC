package main

import (
 "bufio"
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

func main() {
 console := syscall.NewLazyDLL("kernel32.dll").NewProc("SetConsoleOutputCP")
 console.Call(65001)
 input := bufio.NewReader(os.Stdin)
 fmt.Println("DIAGNOSI PC USB 0.2")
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

func runPowerShell(action string) (string, error) {
 var directory [260]uint16
 getDirectory := syscall.NewLazyDLL("kernel32.dll").NewProc("GetSystemDirectoryW")
 size, _, err := getDirectory.Call(uintptr(unsafe.Pointer(&directory[0])), uintptr(len(directory)))
 if size == 0 || size >= uintptr(len(directory)) {
  return "", fmt.Errorf("cartella di sistema non disponibile (%v)", err)
 }
 shell := filepath.Join(syscall.UTF16ToString(directory[:size]), "WindowsPowerShell", "v1.0", "powershell.exe")
 utf16Script := utf16.Encode([]rune("$azioneDiagnosi = '" + action + "'\n" + script))
 encoded := make([]byte, 2*len(utf16Script))
 for i, unit := range utf16Script {
  binary.LittleEndian.PutUint16(encoded[2*i:], unit)
 }
 ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
 defer cancel()
 command := exec.CommandContext(ctx, shell, "-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", base64.StdEncoding.EncodeToString(encoded))
 result, err := command.Output()
 if ctx.Err() != nil { err = ctx.Err() }
 return strings.TrimSpace(string(result)), err
}
