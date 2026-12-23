# Procedura di rilascio

Questa guida spiega come preparare, firmare e controllare una nuova versione di Note Keeper.
I comandi si eseguono dalla cartella principale del progetto, nel terminale predefinito di Linux, salvo dove indicato.

- [Configurazione iniziale](#configurazione-iniziale): si fa una sola volta.
- [Rilascio di una versione](#rilascio-di-una-versione): si ripete a ogni rilascio.
- [Passaggio dalla firma di debug](#passaggio-dalla-firma-di-debug): solo per chi ha già installato una versione di prova su Android.
- [Note per piattaforma](#note-per-piattaforma)
- [Problemi comuni](#problemi-comuni)

## Configurazione iniziale

### 1. Creare la chiave Android

Android accetta un aggiornamento solo se è firmato con la stessa chiave della versione installata.

Prima controllare che la chiave non esista già:

```bash
ls -l ~/note-keeper.jks
```

Se il file esiste, non crearne un altro e passare al punto 2. Altrimenti creare la chiave:

```bash
keytool -genkeypair -v -keystore ~/note-keeper.jks -alias note-keeper -keyalg RSA -keysize 4096 -validity 10000
```

Il comando chiede una password e alcuni dati, come nome e organizzazione. Questi dati saranno visibili nel certificato dell'app.

Limitare l'accesso al file:

```bash
chmod 600 ~/note-keeper.jks
```

Verifica: il comando seguente chiede la password e deve mostrare l'alias `note-keeper`.

```bash
keytool -list -keystore ~/note-keeper.jks
```

> **Importante:** conservare più copie della chiave e della password, in luoghi sicuri e fuori dal repository. Se si perde la chiave, non è più possibile aggiornare le app già installate.

### 2. Configurare la firma

Creare il file `android/key.properties` con un editor di testo:

```properties
storeFile=/home/<utente>/note-keeper.jks
storePassword=<password>
keyAlias=note-keeper
keyPassword=<password>
```

- `storeFile` deve essere un percorso assoluto. Il simbolo `~` non funziona.
- Con la chiave creata al punto 1, `storePassword` e `keyPassword` sono uguali.
- Se la password contiene il carattere `\`, va scritto due volte: `\\`.

Limitare l'accesso al file:

```bash
chmod 600 android/key.properties
```

Verifica: git deve ignorare il file. Il comando deve mostrare una riga che termina con `android/key.properties`.

```bash
git check-ignore -v android/key.properties
```

> **Importante:** non inserire mai la chiave o le password nel repository, nelle chat o nelle segnalazioni.

### 3. Configurare GitHub

1. Aprire il repository su GitHub, poi `Settings` e la sezione dedicata alla sicurezza.
2. Attivare `Private vulnerability reporting`. Serve al link indicato in `SECURITY.md`.
3. Dopo il primo push, aprire la scheda `Actions` e controllare che il workflow `CI` sia terminato senza errori.
4. Aprire `Settings`, poi `Pages`, e in `Source` scegliere `GitHub Actions`. Serve al workflow `Pages`, che pubblica il sito a ogni push su `main` che lo modifica.
5. Se il workflow `Pages` era già fallito, avviarlo di nuovo dalla scheda `Actions`. Poi controllare che si apra https://lucianogrippa.github.io/grippaweb-note-keeper/

## Rilascio di una versione

### 1. Aggiornare la versione

In `pubspec.yaml` modificare la riga `version`, ad esempio da `1.0.0+1` a `1.0.1+2`:

- la parte prima del `+` è la versione mostrata all'utente;
- il numero dopo il `+` deve aumentare a ogni rilascio, altrimenti Android rifiuta l'aggiornamento.

Se cambia la versione principale o secondaria, aggiornare anche la tabella in `SECURITY.md`.

### 2. Eseguire i controlli

```bash
flutter pub get
```

```bash
flutter analyze
```

Risultato atteso: `No issues found!`

```bash
flutter test
```

Risultato atteso: `All tests passed!`

GitHub Actions (`.github/workflows/ci.yml`) esegue gli stessi controlli a ogni push su `develop` e `main` e a ogni pull request.
Su `main`, sulle pull request verso `main` e in avvio manuale prova anche le build Android, Linux, macOS e Windows. Queste build servono solo come controllo: non sono firmate e non vengono pubblicate.

### 3. Creare i pacchetti

Ogni piattaforma desktop va compilata sul proprio sistema operativo.

| Piattaforma | Dove | Comando | Risultato |
| --- | --- | --- | --- |
| Android | Linux, macOS o Windows | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |
| Linux | Linux | `flutter build linux --release` | `build/linux/x64/release/bundle/` |
| macOS | macOS | `flutter build macos --release` | `build/macos/Build/Products/Release/` |
| Windows | Windows, PowerShell | `flutter build windows --release` | `build\windows\x64\runner\Release\` |

Per Linux e Windows va distribuita tutta la cartella, non solo l'eseguibile.

I pacchetti Linux e Windows si possono creare anche senza compilarli a mano: il workflow `Release` (`.github/workflows/release.yml`) parte quando si pubblica un tag, vedere [Pubblicare](#6-pubblicare).

### 4. Verificare la firma Android

Sostituire `<versione>` con una versione presente in `~/Android/sdk/build-tools`:

```bash
~/Android/sdk/build-tools/<versione>/apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Il certificato deve contenere i dati inseriti durante la creazione della chiave. Se compare `DOES NOT VERIFY`, il pacchetto non è firmato: controllare `android/key.properties`.

### 5. Provare su un dispositivo

Collegare un telefono con il debug USB attivo e installare il pacchetto:

```bash
~/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Risultato atteso: `Success`. Poi controllare, usando solo dati di prova:

- [ ] registrazione, logout e login;
- [ ] creazione e modifica di categorie, gruppi e note;
- [ ] nota criptata: il contenuto è nascosto e si può mostrare;
- [ ] ricerca e copia negli appunti;
- [ ] cambio della lingua e del tema;
- [ ] scelta della cartella di backup;
- [ ] backup manuale e ripristino;
- [ ] dati ancora presenti dopo la chiusura e la riapertura dell'app;
- [ ] aggiornamento da una versione precedente senza perdita di dati.

### 6. Pubblicare

1. Portare le modifiche su `main` con una pull request e attendere che la `CI` termini senza errori.
2. Creare e pubblicare un tag uguale alla versione in `pubspec.yaml`, ad esempio `v1.0.1`:

   ```bash
   git switch main && git pull && git tag v1.0.1 && git push origin v1.0.1
   ```

3. Nella scheda `Actions` attendere la fine del workflow `Release`. Esegue i test, crea i pacchetti Linux e Windows e prepara una release in bozza con il file `SHA256SUMS.txt`, che serve a controllarli.
4. Aprire la bozza nella pagina `Releases`, scaricare i pacchetti e provarli. La bozza non è visibile agli utenti.
5. Creare sul proprio computer il pacchetto Android firmato, dallo stesso tag, e allegarlo alla bozza con il nome `note-keeper-v<versione>-android.apk`. Allegare anche il suo codice di controllo, creato con `sha256sum`: `SHA256SUMS.txt` contiene solo i pacchetti Linux e Windows.
6. Premere `Publish release`.

I pacchetti Linux e Windows sono per computer a 64 bit (x64) e non sono firmati: Windows può mostrare un avviso di SmartScreen. Il pacchetto Linux è compilato su Ubuntu 24.04 e può non avviarsi su sistemi più vecchi.

Non allegare mai la chiave, `key.properties`, database o backup.

## Passaggio dalla firma di debug

Un'app installata con la firma di debug non si può aggiornare con quella firmata: va disinstallata.

> **Attenzione:** la disinstallazione elimina tutti i dati, compresi i backup nella cartella predefinita.

1. Nelle impostazioni dell'app scegliere una cartella di backup condivisa, ad esempio in Documenti, e salvare.
2. Eseguire un backup manuale.
3. Copiare su un computer l'intera cartella `note-keeper-backups`, che si trova dentro la cartella scelta. Controllare che contenga una cartella `backup_<data>_<ora>` con il file `manifest.json`.
4. Verificare che il backup si possa ripristinare, ad esempio su un altro dispositivo. Serve la password dell'account salvato nel backup.
5. Solo dopo questa verifica, disinstallare la vecchia app e installare quella firmata.
6. Registrare un account temporaneo, scegliere una cartella di backup, salvare e copiarvi `note-keeper-backups`.
7. Ripristinare il backup. L'account temporaneo viene sostituito da quello originale.

Android può impedire alla nuova installazione di leggere file creati da quella precedente. Per questo la copia sul computer va conservata finché il ripristino non è riuscito.

## Note per piattaforma

- **Windows:** non modificare `CompanyName` e `ProductName` in `windows/runner/Runner.rc`. Indicano la cartella dove si trovano la chiave del database e le impostazioni.
- **Linux e macOS:** non modificare `APPLICATION_ID` e `PRODUCT_BUNDLE_IDENTIFIER`, per lo stesso motivo.
- **macOS:** l'accesso a una cartella di backup scelta dall'utente vale fino alla chiusura dell'app. Al riavvio va scelta di nuovo, oppure si usa la cartella predefinita. Per distribuire l'app ad altri Mac senza avvisi di sicurezza servono anche la firma e la notarizzazione di Apple, non ancora configurate.
- **Android:** il sistema permette di scrivere solo in alcune cartelle condivise. L'app controlla la cartella prima di accettarla.

## Problemi comuni

| Problema | Causa probabile | Soluzione |
| --- | --- | --- |
| `Missing '...' in key.properties` | Manca una voce nel file | Aggiungere la voce indicata |
| `Keystore file ... not found` | Percorso errato in `storeFile` | Usare il percorso assoluto corretto |
| `keystore password was incorrect` | Password errata, oppure `\` non raddoppiato | Correggere `storePassword` e `keyPassword` |
| `INSTALL_PARSE_FAILED_NO_CERTIFICATES` | Pacchetto non firmato | Creare `android/key.properties` e ripetere la build |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | App installata con un'altra firma | Seguire [Passaggio dalla firma di debug](#passaggio-dalla-firma-di-debug) |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | Numero dopo il `+` troppo basso | Aumentarlo in `pubspec.yaml` e ripetere la build |
