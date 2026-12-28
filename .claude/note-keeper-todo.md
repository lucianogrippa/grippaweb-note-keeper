# Note Keeper - cose da fare

Ultimo aggiornamento: 28 dicembre 2026

## Release 1.1.0

### Fatto

- [x] Vecchi segreti dei file `.env` controllati e cambiati, se ancora in uso
- [x] Icona nel menu di Linux verificata
- [x] Aggiornamento sul telefono provato
- [x] Versione `1.1.0+3` e note di rilascio preparate
- [x] Merge di `develop` su `main`
- [x] Compilazioni su `main` riuscite: Android, Linux, Windows e macOS
- [x] Tag `v1.1.0` creato e inviato a GitHub
- [x] Workflow **Release** approvato e concluso senza errori
- [x] Pacchetti scaricati in `/home/luciano/Scaricati/release-packages`
- [x] Somme SHA-256 corrette e app Android firmata con la stessa chiave della 1.0.1
- [x] Release 1.1.0 pubblicata il 24 dicembre 2026, con note e pacchetti corretti: https://github.com/lucianogrippa/grippaweb-note-keeper/releases/tag/v1.1.0
- [x] Pacchetti della release provati

### Da fare

- [x] Tornare sul branch di lavoro con `git switch develop`

## Dopo la release

- [x] Creare un backup nuovo e poi eliminare quelli delle prime versioni, se contengono `master-password.txt` con la chiave in chiaro
- [x] Aggiornamento dalla 1.1.0 alla 1.2.0 proposto dall'app e installato su Android (28 dicembre 2026)

## Release 1.2.0

- [x] Versione `1.2.0+4` e tabella in `SECURITY.md`
- [x] Note di rilascio in inglese: `~/Documenti/note-keeper-v1.2.0-release-notes.md`
- [x] Note di rilascio controllate
- [x] Commit su `develop`
- [x] Push di `develop`
- [x] Merge di `develop` su `main` (pull request #9)
- [x] Compilazioni su `main` riuscite: Android, Linux e Windows. macOS mai partita, per mancanza di computer liberi su GitHub
- [x] Tag `v1.2.0` creato e inviato a GitHub
- [x] Workflow **Release** approvato e riuscito al secondo tentativo
- [x] Somme SHA-256, chiave Android uguale alla 1.1.0, versione e licenza nei pacchetti: corrette
- [x] Pacchetti della bozza provati (28 dicembre 2026)
- [x] Release 1.2.0 pubblicata il 28 dicembre 2026, con note e pacchetti corretti: https://github.com/lucianogrippa/grippaweb-note-keeper/releases/tag/v1.2.0

## Da Fare prossima versione

- [x] Compilazione macOS spenta in `ci.yml`, con istruzioni nella guida per compilarla a mano
- [x] Commit della modifica per macOS
- [ ] Push di `develop` e pull request verso `main`, per aggiornare il sito

- [x] Aggiungere un file di licenza, scegliere tra quelle che permettono tutto per scopi non commerciali ma richiedono permesso a me per quelle commerciali. per richiedere il permesso dovrebbero contattarmi via email o via github.
  - Scelta: PolyForm Noncommercial 1.0.0, in `LICENSE.md`. Citata in README, specifica e sito, inclusa nei pacchetti Linux e Windows
- [x] Email per i permessi commerciali: info@grippaweb.eu, insieme alla issue su GitHub
- [x] Commit delle modifiche per la licenza (`52d551a`)

## Idee per le prossime versioni

Nessuna è ancora decisa.

- [ ] Avviso nell'app per i vecchi backup con la chiave in chiaro
- [ ] Impedire alla tastiera di imparare il testo delle note
- [ ] Applicare subito la nuova durata della sessione, non dal login successivo
- [ ] Aggiornamenti firmati con un clic su Windows e Linux
- [ ] Pacchetto `.deb` per Ubuntu e Debian
- [ ] Versione per iPad (rimandata)

## 2. Prossima release: copia dell'account su un altro dispositivo
- [x] Nella registrazione aggiungere "Ho già un account"
- [x] Nelle impostazioni aggiungere "Copia l'account su un altro dispositivo"
- [x] Passaggio via Wi-Fi o file, protetto da codice casuale e password dell'account
- [x] Permetterla solo se sul nuovo dispositivo non c'è un account
- [ ] Dopo, come passo separato: "Sincronizza ora" tra dispositivi con lo stesso account

### Proposta (approvata il 28 dicembre 2026)

**Obiettivo:** usare lo stesso account su un secondo dispositivo, con le stesse password e le stesse note. Dopo la copia i due dispositivi sono indipendenti: le modifiche non passano da sole dall'uno all'altro.

**Differenza dal trasferimento attuale:** oggi si trasferiscono solo categorie, gruppi e note verso un account già creato. Qui passano anche il profilo e la chiave del database.

#### Come la vede l'utente

Sul dispositivo vecchio:

1. Impostazioni > **Copia l'account su un altro dispositivo**
2. Inserisce la password dell'account
3. Sceglie Wi-Fi o file. L'app mostra un codice casuale e, con il Wi-Fi, anche l'indirizzo

Sul dispositivo nuovo:

1. Nella registrazione sceglie **Ho già un account**
2. Inserisce indirizzo e codice, oppure apre il file e inserisce il codice
3. Inserisce la password dell'account
4. L'app controlla tutto, salva e apre il login

#### Come funziona dentro

- Si riusa ciò che esiste: la copia parte dallo stesso contenuto di un backup, che si può già ripristinare su un altro dispositivo.
- Il contenuto viaggia con la cifratura e il Wi-Fi del trasferimento attuale, ma con un formato distinto: un file di note non può essere scambiato per un account.
- Sul dispositivo nuovo si riusa il ripristino sicuro: copia temporanea, controllo della chiave, annullamento se qualcosa fallisce.
- La master password resta la stessa, quindi il recupero della chiave funziona anche sul dispositivo nuovo.

#### Sicurezza

- **Due protezioni:** il codice casuale apre il pacchetto, la password dell'account apre la chiave del database. Con una sola delle due non si legge nulla.
- La password dell'account non viene mai inviata. Il codice non va mandato insieme al file.
- Con il Wi-Fi valgono i limiti attuali: solo rete locale, finestra aperta, massimo 10 minuti.
- Se sul dispositivo nuovo c'è già un account, l'app rifiuta la copia: non sovrascrive mai dati.
- La sessione di accesso non viene copiata: sul dispositivo nuovo serve il login.
- Limite da spiegare all'utente: i due dispositivi hanno la stessa chiave. Se uno viene rubato, cancellare l'app dall'altro non protegge i dati.

#### Decisioni prese

- [x] Wi-Fi e file, tutti e due subito
- [x] Copiare sempre tutto l'account. Per una parte delle note c'è già il trasferimento
- [x] Non copiare le impostazioni, come lingua e blocco automatico: restano di ogni dispositivo

#### Passi di lavoro

- [x] Formato del pacchetto account, con test
- [x] Servizio che prepara e importa la copia, riusando backup e ripristino
- [x] Pagina nelle impostazioni e scelta "Ho già un account" nella registrazione
- [x] Testi in italiano e inglese
- [x] Test degli errori: codice o password sbagliati, file danneggiato, account già presente, interruzione a metà
- [x] Prova reale tra due dispositivi di prova su Linux (28 dicembre 2026)
- [x] Prova reale tra Linux e Android, in entrambe le direzioni (28 dicembre 2026)
- [x] Commit della copia dell'account (`43a25a3`)
- [x] Specifica, diagrammi, `SECURITY.md`, guide nelle due lingue e schermate

### Eliminazione dell'account (chiesta il 28 dicembre 2026)

- [x] Sezione in fondo alle impostazioni, con codice da riscrivere e password attuale
- [x] Backup e vecchi database eliminati solo se richiesto
- [x] Annullamento se un passo fallisce, completamento all'avvio se si interrompe
- [x] Test, testi nelle due lingue, specifica, diagrammi, `SECURITY.md` e guide
- [x] Avvio di prova separato per Linux: `./tool/run_isolated.sh`, dati in `~/note-keeper-test`
- [x] Commit dell'avvio di prova (`449588e`)
- [x] Prova reale su Linux, con dati di prova (28 dicembre 2026)
- [x] Prova reale su Android, con dati di prova (28 dicembre 2026)
- [x] Push di `develop` (28 dicembre 2026)
- [x] Commit dell'eliminazione dell'account (`36426f6`)

#### Dopo, separato: "Sincronizza ora"

- Le note hanno già identificativo e data dell'ultima modifica, quindi unire le modifiche è in gran parte pronto.
- Mancano le **eliminazioni**: oggi una nota cancellata su un dispositivo tornerebbe dall'altro. Bisogna registrare cosa è stato cancellato e quando.
- Va deciso cosa fare se la stessa nota cambia su tutti e due i dispositivi: oggi vince la più recente e l'altra versione si perde.
- Per questo conviene farlo in una release successiva.
