
## Descrizione

Si vuole realizzare un software dove poter memorizzare informazioni (denominate per semplicità come Note) dei propri accounts, sottoscrizioni, abbonamenti ecc. In maniera sicura e organizzata.

L'applicazione:
- Deve poter essere installata sul Desktop Linux, Windows e mobile.  Non nel Browser
- Avere possibilmente un unico code base per facilitarne la manutenzione.

- Deve lavorare offline.
- Ha un unico utente.
- Deve avere un database locale e memorizzare solo i dati del profilo utente strettamente necessari per poter proteggere il contenuto. (nome, cognome, email e password).

- Sia la master password per criptare il database che la password utente, usata per proteggere il contenuto delle Note, saranno memorizzate in maniera sicura e non in chiaro e possibilmente: La master password nel dispositivo e la password dell’utente nel database.

Le note, saranno memorizzare in maniera organizzata nel database, nello specifico le possiamo associarle ad un solo Gruppo che ne caratterizza l'uso.
Ad esempio il Pin della card sarà associato al gruppo Unicredit, lo stesso vale per il Mobile Token e l'indirizzo della filiale o semplicemente il nome del responsabile ecc.
il Gruppo potrà essere associato ad una sola Categoria ad esempio il Gruppo Unicredit sarà associato alla Categoria Conti e Finanziarie, Il Gruppo Netflix sarà associato alla categoria TV Abbonamenti.

Questa classificazione mi permette di poter organizzare le note in maniera ordinata.
Banche & Finanziamenti >> Unicredit >
>>>> Mobile Token
>>>> Pin Carta
>>>> Indirizzo della filiale

L'utente deve poter creare sia i gruppi che le categorie inserendo un nome e una descrizione per la categoria. Solo il nome per il gruppo.
In questo modo nella prima schermata dell'applicazione si vedrà l'elenco delle categorie e selezionata la categoria, l'elenco dei gruppi associati alla categoria.
Selezionato il Gruppo vedrò un elenco di note associate a quel gruppo specifico.
Inoltre per categorie, gruppi e note verrà mostrata la data di ultima modifica.

Le note saranno rappresentate sottoforma di card con un titolo, breve descrizione max 255 caratteri e il contenuto.
Se l'utente ha scelto di criptare il contenuto la card lo nasconde e verrà visualizzato decriptato dopo che avrà cliccato su una icona a forma di occhio o lucchetto.
Il contenuto non criptato sarà visibile nel body della card.

L'utente inoltre deve poter copiare il contenuto, o il titolo.

L'utente ha quindi la possibilità di inserire le note e decidere se il contenuto verrà criptato o meno. Potrà effettuare una ricerca delle note da qualsiasi schermata dell'applicazione.
La ricerca avverrà per titolo, contenuto (se non criptato) e descrizione.

L’applicazione deve permettere all’utente di effettuare il backup sia del database che della master password.
Inoltre deve permettere anche il ripristino da un backup. Pertanto deve memorizzare lo storico e mantenere i backup per almeno 30 giorni (configurabile dai settings, anche senza scadenza).
L’utente nella fase di ripristino, sceglie se ripristinare l’ultimo backup oppure dallo storico.
L’utente, dai settings può scegliere se il backup avviene in automatico.
Il backup automatico avviene ogni giorno. L'app controlla se è necessario all'avvio e poi ogni ora.

Ogni backup contiene il database, la chiave del database e il salt. La chiave è criptata con l'hash Argon2 della password utente, quindi per il ripristino serve la password del profilo salvato nel backup.
Il ripristino funziona anche su un altro dispositivo: sostituisce tutti i dati, profilo compreso. Se il profilo ripristinato ha un'email o una password diversa, l'app chiede di nuovo il login.
I backup creati dalle versioni precedenti non contengono il salt: si possono ripristinare solo sul dispositivo di origine.

L'utente può inviare categorie, gruppi e note a un altro dispositivo con un file criptato o via Wi-Fi. La funzione è nei settings, alla voce "Trasferimento tra dispositivi". A differenza del ripristino di un backup, l'importazione aggiunge e aggiorna i dati senza sostituire quelli già presenti.

Per esportare su file:
- l'utente seleziona una o più categorie, gruppi o note, inserisce la password attuale e sceglie una cartella;
- l'app crea un file `.nktransfer` e mostra il codice per aprirlo. Il codice è casuale, viene mostrato una sola volta e non va inviato insieme al file;
- una nota viene sempre esportata con il nome del suo gruppo e della sua categoria.

Per inviare via Wi-Fi, con i due dispositivi sulla stessa rete:
- chi invia seleziona gli elementi, sceglie "Invia via Wi-Fi" e inserisce la password attuale. L'app mostra un indirizzo e un codice;
- chi riceve sceglie "Ricevi via Wi-Fi" e inserisce indirizzo e codice;
- i dati sono disponibili finché la finestra di chi invia è aperta, per un massimo di 10 minuti.

I dati passano direttamente tra i due dispositivi, già criptati come nel file, senza server esterni. L'app accetta solo indirizzi della rete locale.
Chi invia riceve la connessione sulla porta TCP 47821 (se è occupata, l'app ne usa un'altra e la mostra nell'indirizzo). Se un firewall la blocca, bisogna aprirla sul dispositivo che invia. Alcune reti, come quelle per gli ospiti, non permettono ai dispositivi di comunicare tra loro: in questo caso si usa il file.

Per importare:
- l'utente sceglie il file e inserisce il codice, oppure riceve i dati via Wi-Fi;
- l'app mostra un'anteprima e salva i dati solo dopo la conferma;
- i dati vengono collegati al profilo del dispositivo e le note criptate vengono criptate di nuovo con la sua chiave. I due profili possono essere diversi.

Regole dell'importazione:
- lo stesso elemento (stesso identificativo) viene aggiornato solo se la versione importata è più recente. Il confronto usa la data di ultima modifica, quindi gli orologi dei dispositivi devono essere corretti;
- categorie e gruppi diversi ma con lo stesso nome vengono uniti;
- una nota nuova con un titolo già usato nel gruppo viene rinominata, ad esempio "PIN (2)";
- le eliminazioni non vengono trasferite: è un invio, non una sincronizzazione.

Il contenuto è criptato con AES-GCM. La chiave è derivata dal codice con Argon2id e un salt casuale salvato insieme ai dati.

L'applicazione è multilingue. Le lingue disponibili sono italiano e inglese.
L'utente sceglie la lingua dai settings e la modifica è immediata. Di default l'app usa la lingua principale del dispositivo. Se questa non è disponibile, usa l'inglese.
Categorie, gruppi e note scritti dall'utente non vengono tradotti.

Per aggiungere una lingua:
- creare `lib/l10n/app_<codice>.arb` con gli stessi testi di `app_en.arb`, compreso `languageName` (il nome della lingua mostrato nei settings);
- eseguire `flutter pub get`, che genera il codice;
- per macOS, aggiungere il codice a `CFBundleLocalizations` in `macos/Runner/Info.plist`.

L'interfaccia usa il font Roboto, incluso nell'app: l'aspetto è uguale su ogni piattaforma, anche offline. L'utente può scegliere il tema chiaro, scuro o quello del sistema.
In ogni pagina il pulsante per aggiungere un elemento è in basso a destra.

L'icona dell'app è un foglio con un lucchetto. Lo script `tool/build_icons.py` la disegna e crea i file per ogni piattaforma e per il sito: per modificarla si cambia lo script, non le singole immagini. Richiede Python 3 e la libreria Pillow.

Quando l'applicazione viene lanciata, verifica se nel secure storage del dispositivo è presente la master password e se nel database esiste il profilo utente.

Se manca la master password (primo avvio) o il profilo utente, l'applicazione mostra il form di registrazione. L'applicazione non genera mai la master password: è l'utente a sceglierla. Il form chiede:
- nome, cognome, email, password e conferma password;
- master password e conferma master password.

Prima di salvare, il form verifica che:
- i campi siano compilati, senza i caratteri `<`, `>`, `{` e `}`, e l'email abbia un formato corretto;
- la password e la master password abbiano almeno 8 caratteri, con una maiuscola, una minuscola, un numero e un carattere speciale;
- la master password sia diversa dalla password utente;
- le conferme coincidano.

Al salvataggio, l'applicazione:
- elimina un eventuale database rimasto senza profilo utente;
- deriva una chiave dalla master password (SHA-256 e poi [Argon2](https://en.wikipedia.org/wiki/Argon2)) e memorizza solo la chiave nel secure storage, mai la master password in chiaro;
- crea il database criptato con questa chiave;
- crea il profilo utente nel database.

Se un passaggio fallisce, database e chiave vengono rimossi e l'utente può ripetere la registrazione.
La master password viene chiesta solo in fase di registrazione. Agli avvii successivi l'applicazione legge la chiave dal secure storage.

Se il profilo utente esiste:

- se il profilo esiste e non è mai stato effettuato un login allora mostra il form di login (email e password), il login crea un token con una validità di 30 gg (ma è configurabile dai settings). Se la durata è "Login a ogni avvio", la sessione termina alla chiusura dell'app. Il token è firmato con l'hash della password utente: se viene modificato, l'app chiede di nuovo il login.

-  se è stato effettuato il login o nel secure storage è presente il  token, verifica validità per poter visualizzare la prima pagina delle categorie.

## Organizzazione progetto

Il progetto è realizzato con Flutter in dart, il codice sorgente è tutto in [lib](../lib)

<p>
in [app](../lib/app) è presente la business logic e il domain + persistenza

- [domain](../lib/app/domain) tutte le classi del dominio 
- [notifiers](../lib/app/notifiers) le classi che devono cambiare lo stato e notificare i cambiamenti
- [providers](../lib/app/providers) sono configurati i locator GetIt e il router
- [repositories](../lib/app/repositories) gestisce la persistenza nel db Hive
- [services](../lib/app/services) sono tutte le classi dei services
- [theme](../lib/app/theme) gestisce il tema dell'applicazione (colori, forme e font) e switch
</p>

<p>
In [features](../lib/features) sono presenti tutti i Widgets e le pagine che compongono il layout e la UI dell'applicazione.

- [common](../lib/features/common) elementi della UI comune 
- [home](../lib/features/home) il layout e le pagine della home, gruppi e note
- [login](../lib/features/login) la Longin page
- [registration](../lib/features/registration)  la registrazione
- [settings](../lib/features/settings)  la pagina dei settings
- [transfer](../lib/features/transfer)  l'esportazione e l'importazione tra dispositivi
- [widgets](../lib/features/widgets)  i widget comuni a più pagine, come le schede, le sezioni e la conferma di eliminazione.

</p>

<p>
Nella cartella [test](../test) sono presenti i test unitari e i test widget dell'applicazione.
</p>

<p>
Nella cartella [site](../site) sono presenti le pagine del sito con la guida utente e la guida sviluppatore, pubblicate su GitHub Pages.
Lo script `tool/build_site.sh` prepara il sito in `build/site`. Le schermate si ricreano, con dati inventati, con `flutter test tool/screenshots_test.dart`.
</p>

# Dipendenze

Per il progetto sono stati utilizzati i seguenti packages.

- [go_router](https://pub.dev/documentation/go_router/latest/topics/Get%20started-topic.html) per la gestione del routing
- [get_it](https://pub.dev/packages/get_it) per la gestione dei locator
- [provider](https://pub.dev/packages/provider) per la gestione dello stato
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) per la gestione della master password
- [hive_flutter](https://pub.dev/packages/hive_ce) per la gestione del database locale
- [argon2](https://pub.dev/packages/argon2) per la gestione della password dell'utente
- [shared_preferences](https://pub.dev/packages/shared_preferences) per la gestione delle preferenze dell'applicazione

# Rilascio

La procedura per firmare, controllare e pubblicare una versione è descritta in [RELEASE.md](RELEASE.md).

# Regole da seguire

- Aggiornare sempre la documentazione dopo ogni sviluppo, comprese le guide in `site` e le schermate se cambia l'interfaccia
- Aggiornare o creare i tests per i widget , services , repository ecc.
- Mantenere saempre la logica architetturale dell'applicazione.