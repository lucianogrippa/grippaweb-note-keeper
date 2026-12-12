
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
Inoltre per entrambi verrà mostrata la data di ultima modifica.

Le note saranno rappresentate sottoforma di card con un titolo, breve descrizione max 255 caratteri e il contenuto.
Se l'utente ha scelto di criptare il contenuto la card lo nasconde e verrà visualizzato decriptato dopo che avrà cliccato su una icona a forma di occhio o lucchetto.
Il contenuto non criptato sarà visibile nel body della card.

L'utente inoltre deve poter copiare il contenuto, o il titolo.

L'utente ha quindi la possibilità di inserire le note e decidere se il contenuto verrà criptato o meno. Potrà effettuare una ricerca delle note da qualsiasi schermata dell'applicazione.
La ricerca avverrà per titolo, contenuto (se non criptato) e descrizione.

L’applicazione deve permettere all’utente di effettuare il backup sia del database che della master password.
Inoltre deve permettere anche il ripristino da un backup. Pertanto deve memorizzare lo storico e mantenere i backup per almeno 30 giorni (configurabile dai settings).
L’utente nella fase di ripristino, sceglie se ripristinare l’ultimo backup oppure dallo storico.
L’utente, dai settings può scegliere se il backup avviene in automatico.
Il backup automatico avviene ogni giorno.

Quando l'applicazione viene lanciata per la prima volta, deve verificare se il file del database è presente nel sistema.

Se il file non è presente, l’applicazione:
- Genera una master password con algoritmo di hashing SHA-256
- Memorizza la master password nel secure storage del dispositivo. Questa sarà utilizzata successivamente per criptare il database e per derivare la password dell'utente.
- Crea il database (file) impostando una password derivata dalla master password. (Argon2 https://en.wikipedia.org/wiki/Argon.)

Se il file è presente e anche dopo aver creato un nuovo database:
L’applicazione verifica se nel database esiste il profilo utente:

- se il profilo utente non esiste, mostra un form di registrazione che permette di creare il profilo. (nome cognome email, password e conferma password).
  Prima di salvare verifica la validità dei campi che non contengano stringhe tipo parentesi angolari ecc. e che l'email abbia un formato corretto.
  Al salvataggio, nel db crea il profilo utente.

- se il profilo esiste e non è mai stato effettuato un login allora mostra il form di login (email e password), il login crea un token con una validità di 30 gg (ma è configurabile).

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
- [theme](../lib/app/theme) gestisce il tema dell'applicazione e switch
</p>

<p>
In [features](../lib/features) sono presenti tutti i Widgets e le pagine che compongono il layout e la UI dell'applicazione.

- [common](../lib/features/common) elementi della UI comune 
- [home](../lib/features/home) il layout e le pagine della home, gruppi e note
- [login](../lib/features/login) la Longin page
- [registration](../lib/features/registration)  la registrazione
- [settings](../lib/features/settings)  la pagina dei settings
- [widgets](../lib/features/widgets)  tutti i custom widgets dell'applicazione.

</p>

<p>
Nella cartella [test](../test) sono presenti i test unitari e i test widget dell'applicazione.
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

# Regole da seguire

- Aggiornare sempre la documentazione dopo ogni sviluppo
- Aggiornare o creare i tests per i widget , services , repository ecc.
- Mantenere saempre la logica architetturale dell'applicazione.