// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get languageName => 'Italiano';

  @override
  String get cancel => 'Annulla';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get close => 'Chiudi';

  @override
  String get confirm => 'Conferma';

  @override
  String get name => 'Nome';

  @override
  String get description => 'Descrizione';

  @override
  String get content => 'Contenuto';

  @override
  String get title => 'Titolo';

  @override
  String get settings => 'Impostazioni';

  @override
  String get logout => 'Esci';

  @override
  String modifiedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Modificato: $dateString';
  }

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String themeSaveFailed(Object error) {
    return 'Impossibile salvare il tema: $error';
  }

  @override
  String get loginTitle => 'Accedi al tuo account';

  @override
  String get login => 'Accedi';

  @override
  String get emailHint => 'Inserisci la tua email';

  @override
  String get passwordHint => 'Inserisci la tua password';

  @override
  String get emailRequired => 'Inserisci la tua email';

  @override
  String get emailInvalid => 'Inserisci un indirizzo email valido';

  @override
  String get passwordRequired => 'Inserisci la tua password';

  @override
  String get invalidCredentials => 'Email o password non validi';

  @override
  String get registrationTitle => 'Registrazione';

  @override
  String get profileInformation => 'Informazioni del profilo';

  @override
  String get firstNameHint => 'Inserisci il tuo nome';

  @override
  String get lastNameHint => 'Inserisci il tuo cognome';

  @override
  String get firstNameRequired => 'Inserisci il tuo nome';

  @override
  String get lastNameRequired => 'Inserisci il tuo cognome';

  @override
  String get confirmPasswordHint => 'Conferma la tua password';

  @override
  String get masterPassword => 'Master password';

  @override
  String get masterPasswordInfo =>
      'Cripta il database su questo dispositivo e deve essere diversa dalla password del tuo account.';

  @override
  String get masterPasswordHint => 'Crea la tua master password';

  @override
  String get confirmMasterPasswordHint => 'Conferma la tua master password';

  @override
  String get register => 'Registrati';

  @override
  String get clear => 'Svuota';

  @override
  String forbiddenCharacters(String characters) {
    return 'I caratteri $characters non sono ammessi';
  }

  @override
  String get passwordCriteria =>
      'La password non rispetta i criteri: 8 caratteri, 1 maiuscola, 1 minuscola, 1 numero, 1 carattere speciale.';

  @override
  String get confirmPasswordRequired => 'Conferma la tua password';

  @override
  String get passwordsMismatch => 'Le password non coincidono';

  @override
  String get masterPasswordRequired => 'Inserisci la tua master password';

  @override
  String get masterPasswordMustDiffer =>
      'La master password deve essere diversa dalla tua password';

  @override
  String get confirmMasterPasswordRequired => 'Conferma la tua master password';

  @override
  String get masterPasswordsMismatch => 'Le master password non coincidono';

  @override
  String get formHasErrors => 'Correggi gli errori nel modulo';

  @override
  String get processingData => 'Elaborazione in corso';

  @override
  String get accountCreated => 'Account creato';

  @override
  String get accountCreationFailed => 'Impossibile creare l\'account';

  @override
  String genericError(Object error) {
    return 'Errore: $error';
  }

  @override
  String get sessionExpired => 'Sessione scaduta. Accedi di nuovo.';

  @override
  String get emptyCategories => 'Usa il pulsante + per aggiungere categorie.';

  @override
  String get newCategory => 'Nuova categoria';

  @override
  String get addCategory => 'Aggiungi categoria';

  @override
  String get editCategoryTitle => 'Modifica categoria';

  @override
  String get editCategory => 'Modifica categoria';

  @override
  String get deleteCategoryTitle => 'Elimina categoria';

  @override
  String get deleteCategory => 'Elimina categoria';

  @override
  String get deleteCategoryMessage =>
      'Vuoi eliminare questa categoria? Le categorie che contengono gruppi non possono essere eliminate.';

  @override
  String get categoryHasGroups =>
      'Impossibile eliminare una categoria che contiene gruppi.';

  @override
  String get categoryNotSaved =>
      'Categoria non salvata: il nome potrebbe esistere già';

  @override
  String categorySaveFailed(Object error) {
    return 'Impossibile salvare la categoria: $error';
  }

  @override
  String get categoryNameRequired => 'Il nome della categoria è obbligatorio';

  @override
  String categoryNameTooLong(int max) {
    return 'Il nome della categoria non può superare $max caratteri';
  }

  @override
  String get categoryDescriptionRequired =>
      'La descrizione della categoria è obbligatoria';

  @override
  String categoryDescriptionTooLong(int max) {
    return 'La descrizione della categoria non può superare $max caratteri';
  }

  @override
  String get categoryNotFound => 'Categoria non trovata.';

  @override
  String get groups => 'Gruppi';

  @override
  String get emptyGroups => 'Usa il pulsante + per aggiungere gruppi.';

  @override
  String get newGroup => 'Nuovo gruppo';

  @override
  String get addGroup => 'Aggiungi gruppo';

  @override
  String get editGroupTitle => 'Modifica gruppo';

  @override
  String get editGroup => 'Modifica gruppo';

  @override
  String get deleteGroupTitle => 'Elimina gruppo';

  @override
  String get deleteGroup => 'Elimina gruppo';

  @override
  String get deleteGroupMessage =>
      'Vuoi eliminare questo gruppo? I gruppi che contengono note non possono essere eliminati.';

  @override
  String get groupHasNotes =>
      'Impossibile eliminare un gruppo che contiene note.';

  @override
  String get groupNameRequired => 'Il nome del gruppo è obbligatorio';

  @override
  String get groupNotSaved => 'Impossibile salvare il gruppo.';

  @override
  String groupSaveFailed(Object error) {
    return 'Impossibile salvare il gruppo: $error';
  }

  @override
  String get groupNotDeleted => 'Impossibile eliminare il gruppo.';

  @override
  String groupDeleteFailed(Object error) {
    return 'Impossibile eliminare il gruppo: $error';
  }

  @override
  String groupsLoadFailed(Object error) {
    return 'Impossibile caricare i gruppi: $error';
  }

  @override
  String get groupNotFound => 'Gruppo non trovato.';

  @override
  String get groupClosed => 'Il gruppo non è più aperto.';

  @override
  String get notes => 'Note';

  @override
  String get emptyNotes => 'Usa il pulsante + per aggiungere note.';

  @override
  String get newNote => 'Nuova nota';

  @override
  String get addNote => 'Aggiungi nota';

  @override
  String get editNoteTitle => 'Modifica nota';

  @override
  String get editNote => 'Modifica nota';

  @override
  String get deleteNoteTitle => 'Elimina nota';

  @override
  String get deleteNote => 'Elimina nota';

  @override
  String get deleteNoteMessage => 'Vuoi eliminare questa nota?';

  @override
  String get noteNotDeleted => 'Impossibile eliminare la nota.';

  @override
  String noteDeleteFailed(Object error) {
    return 'Impossibile eliminare la nota: $error';
  }

  @override
  String get noteNotFound => 'Nota non trovata.';

  @override
  String get noteUnavailable => 'La nota non è più disponibile.';

  @override
  String notesLoadFailed(Object error) {
    return 'Impossibile caricare le note: $error';
  }

  @override
  String noteSavedReloadFailed(Object error) {
    return 'Nota salvata, ma non è stato possibile ricaricare le note: $error';
  }

  @override
  String noteSaveFailed(Object error) {
    return 'Impossibile salvare la nota: $error';
  }

  @override
  String get noteRejected =>
      'Controlla il titolo e le impostazioni di crittografia.';

  @override
  String get noteNotDecrypted => 'Impossibile decriptare la nota.';

  @override
  String noteDecryptFailed(Object error) {
    return 'Impossibile decriptare la nota: $error';
  }

  @override
  String get showContent => 'Mostra contenuto';

  @override
  String get hideContent => 'Nascondi contenuto';

  @override
  String get copyNote => 'Copia nota';

  @override
  String get copyTitle => 'Copia titolo';

  @override
  String get copyContent => 'Copia contenuto';

  @override
  String get titleCopied => 'Titolo copiato negli appunti.';

  @override
  String get contentCopied => 'Contenuto copiato negli appunti.';

  @override
  String copyFailed(Object error) {
    return 'Impossibile copiare negli appunti: $error';
  }

  @override
  String get clipboardUnavailable => 'Gli appunti non sono disponibili.';

  @override
  String get titleRequired => 'Il titolo è obbligatorio';

  @override
  String get encryptNote => 'Cripta nota';

  @override
  String get searchNotes => 'Cerca note';

  @override
  String get searchFieldLabel => 'Cerca in titoli, descrizioni e contenuti';

  @override
  String get clearSearch => 'Cancella ricerca';

  @override
  String get closeSearch => 'Chiudi ricerca';

  @override
  String get searchPrompt =>
      'Scrivi un titolo, una descrizione o un contenuto da cercare.';

  @override
  String searchFailed(Object error) {
    return 'Impossibile cercare le note: $error';
  }

  @override
  String get searchNoResults => 'Nessuna nota corrisponde alla ricerca.';

  @override
  String get language => 'Lingua';

  @override
  String get languageLabel => 'Lingua dell\'applicazione';

  @override
  String get languageDevice => 'Lingua del dispositivo';

  @override
  String get languageSaveFailed => 'Impossibile salvare la lingua';

  @override
  String get session => 'Sessione';

  @override
  String get sessionDuration => 'Durata massima della sessione';

  @override
  String get sessionDurationHelp => 'Vale dal prossimo login';

  @override
  String get loginAtEveryStart => 'Login a ogni avvio';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore',
      one: '1 ora',
    );
    return '$_temp0';
  }

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get settingsSaved => 'Impostazioni salvate';

  @override
  String get settingsSaveFailed => 'Impossibile salvare le impostazioni';

  @override
  String get backup => 'Backup';

  @override
  String get backupRetention => 'Giorni di permanenza del backup nello storico';

  @override
  String get neverDeleted => 'Mai eliminati';

  @override
  String get automaticBackup => 'Backup automatico';

  @override
  String get automaticBackupHelp =>
      'Se attivo, viene creato un backup ogni giorno';

  @override
  String get backupLocation => 'Posizione del backup sul disco';

  @override
  String get backupLocationUnavailable =>
      'La cartella di backup non è accessibile. Scegline un\'altra.';

  @override
  String get defaultFolder => 'Cartella predefinita';

  @override
  String get change => 'Cambia';

  @override
  String get select => 'Seleziona';

  @override
  String get useDefaultLocation => 'Usa posizione predefinita';

  @override
  String get createBackup => 'Esegui backup';

  @override
  String get createBackupMessage =>
      'Inserisci la password attuale per creare il backup.';

  @override
  String get backupCreated => 'Backup creato';

  @override
  String get backupCreationFailed => 'Impossibile creare il backup';

  @override
  String get backupInProgress => 'È già in corso un\'operazione di backup';

  @override
  String get currentPassword => 'Password attuale';

  @override
  String get backupPassword => 'Password del backup';

  @override
  String get invalidPassword => 'Password non valida';

  @override
  String get restore => 'Ripristina';

  @override
  String get restoreBackup => 'Ripristina backup';

  @override
  String restoreBackupMessage(String date) {
    return 'Ripristina il backup del $date.\nInserisci la password del profilo salvato nel backup.';
  }

  @override
  String get backupRestored => 'Backup ripristinato';

  @override
  String get backupRestoreFailed => 'Impossibile ripristinare il backup';

  @override
  String get deleteBackup => 'Elimina backup';

  @override
  String deleteBackupMessage(String name) {
    return 'Eliminare definitivamente $name?';
  }

  @override
  String get backupDeleteFailed => 'Impossibile eliminare il backup';

  @override
  String get history => 'Storico';

  @override
  String get backupHistory => 'Storico backup';

  @override
  String get noBackups => 'Nessun backup disponibile';

  @override
  String backupDate(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String backupDateLabel(String date) {
    return 'Data: $date';
  }

  @override
  String backupArchive(String name) {
    return 'Archivio: $name';
  }

  @override
  String get backupAutomatic => 'Automatico';

  @override
  String get backupManual => 'Manuale';

  @override
  String get transfer => 'Trasferimento tra dispositivi';

  @override
  String get transferHelp =>
      'Invia categorie, gruppi e note a un altro dispositivo con un file criptato o via Wi-Fi.';

  @override
  String get transferOpen => 'Esporta o importa';

  @override
  String get transferLoadFailed =>
      'Impossibile caricare gli elementi da esportare';

  @override
  String get accountCopy => 'Copia l\'account su un altro dispositivo';

  @override
  String get accountCopyHelp =>
      'Usa lo stesso account, con le sue password e tutte le note, su un dispositivo dove non c\'è ancora un account. Dopo la copia i due dispositivi sono indipendenti: le modifiche successive non passano dall\'uno all\'altro.';

  @override
  String get accountCopyPasswordMessage =>
      'Inserisci la password attuale per copiare l\'account.';

  @override
  String get accountCopySendHelp =>
      'Sull\'altro dispositivo, collegato alla stessa rete, apri Note Keeper e nella registrazione scegli \"Ho già un account\", poi \"Ricevi via Wi-Fi\". Inserisci questi valori e la password di questo account. Tieni aperta questa finestra.';

  @override
  String get accountCopyFailed => 'Impossibile copiare l\'account';

  @override
  String get accountCopyTooLarge =>
      'L\'account è troppo grande per essere copiato. Usa un backup.';

  @override
  String get accountReceive => 'Ho già un account';

  @override
  String get accountReceiveHelp =>
      'Sul dispositivo con l\'account apri le Impostazioni e scegli \"Copia l\'account su un altro dispositivo\". Poi ricevilo qui. Servono il codice mostrato lì e la password dell\'account.';

  @override
  String get accountReceivePasswordMessage =>
      'Inserisci la password dell\'account che stai copiando.';

  @override
  String get accountReceiveCreateNew => 'Crea un nuovo account';

  @override
  String get accountReceived =>
      'Account copiato. Accedi con la stessa email e la stessa password.';

  @override
  String get accountReceiveFailed => 'L\'account non è stato copiato. Riprova.';

  @override
  String get accountReceiveExists =>
      'Su questo dispositivo c\'è già un account, che non è stato modificato.';

  @override
  String get deleteAccount => 'Elimina account';

  @override
  String get deleteAccountHelp =>
      'Elimina da questo dispositivo il profilo, tutte le note e la chiave del database. Gli altri dispositivi con una copia dell\'account non cambiano.';

  @override
  String get deleteAccountWarning =>
      'Questa operazione non si può annullare. Se le note potrebbero servirti ancora, fai prima un backup.';

  @override
  String get deleteAccountCopies =>
      'Elimina anche i backup e i vecchi database messi da parte';

  @override
  String get deleteAccountCopiesHelp =>
      'I backup vengono eliminati solo dalla cartella scelta nelle impostazioni. Senza questa opzione restano, e si possono ripristinare con la password di questo account.';

  @override
  String get deleteAccountCodeHelp => 'Per confermare, scrivi questo codice:';

  @override
  String get deleteAccountCode => 'Codice di conferma';

  @override
  String get deleteAccountDone => 'Account eliminato';

  @override
  String get deleteAccountFailed =>
      'L\'account non è stato eliminato. Riprova.';

  @override
  String get deleteAccountCopiesFailed =>
      'La cartella dei backup non è accessibile, quindi l\'account non è stato eliminato. Controlla la cartella, oppure togli l\'eliminazione dei backup.';

  @override
  String get exportItems => 'Esporta';

  @override
  String get exportHelp =>
      'Scegli cosa inviare, poi salvalo in un file criptato o invialo via Wi-Fi.';

  @override
  String get exportPasswordMessage =>
      'Inserisci la password attuale per esportare gli elementi selezionati.';

  @override
  String exportSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi selezionati',
      one: '1 elemento selezionato',
      zero: 'Nessun elemento selezionato',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get exportCompleted => 'Esportazione completata';

  @override
  String exportFile(String path) {
    return 'File: $path';
  }

  @override
  String get exportCodeHelp =>
      'Per aprire il file serve questo codice. Annotalo ora: non viene più mostrato. Non inviarlo insieme al file.';

  @override
  String get exportDeleteHelp => 'Elimina il file dopo averlo importato.';

  @override
  String get copyCode => 'Copia codice';

  @override
  String get codeCopied => 'Codice copiato negli appunti.';

  @override
  String get exportFailed => 'Impossibile esportare gli elementi';

  @override
  String get exportLocationUnavailable =>
      'La cartella non è accessibile. Scegline un\'altra.';

  @override
  String exportNoteUnreadable(String title) {
    return 'Nessun elemento esportato: la nota \"$title\" non può essere decriptata';
  }

  @override
  String get importItems => 'Importa';

  @override
  String get importHelp =>
      'Scegli un file creato su un altro dispositivo o ricevi i dati via Wi-Fi. Puoi controllare le modifiche prima di salvarle.';

  @override
  String get importChooseFile => 'Scegli file';

  @override
  String get importCodeMessage =>
      'Inserisci il codice mostrato alla creazione del file.';

  @override
  String get importCode => 'Codice';

  @override
  String get importContinue => 'Continua';

  @override
  String get importPreview => 'Anteprima dell\'importazione';

  @override
  String importExportedOn(String date) {
    return 'File creato il $date';
  }

  @override
  String importNewItems(int categories, int groups, int notes) {
    String _temp0 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categorie',
      one: '1 categoria',
    );
    String _temp1 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups gruppi',
      one: '1 gruppo',
    );
    String _temp2 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '$notes note',
      one: '1 nota',
    );
    return 'Nuovi: $_temp0, $_temp1, $_temp2';
  }

  @override
  String importUnchanged(int count) {
    return 'Già aggiornati: $count';
  }

  @override
  String importReplaced(int count) {
    return 'Sostituiti su questo dispositivo da una versione più recente ($count)';
  }

  @override
  String importKept(int count) {
    return 'Non importati: su questo dispositivo c\'è una versione più recente ($count)';
  }

  @override
  String importMerged(int count) {
    return 'Uniti a quelli con lo stesso nome ($count)';
  }

  @override
  String importRenamed(int count) {
    return 'Rinominati, perché il titolo è già usato ($count)';
  }

  @override
  String get importNoChanges =>
      'Non c\'è nulla da importare: il dispositivo è già aggiornato.';

  @override
  String get importCompleted => 'Importazione completata';

  @override
  String get importFailed => 'Impossibile importare il file';

  @override
  String get importIncomplete =>
      'L\'importazione si è interrotta prima della fine. Importa di nuovo il file per completarla.';

  @override
  String get importFileInvalid => 'Il file non è un\'esportazione valida';

  @override
  String get importFileUnsupported =>
      'Il file è stato creato da una versione più recente. Aggiorna l\'applicazione.';

  @override
  String get importCodeInvalid =>
      'Il codice è errato o i dati sono danneggiati';

  @override
  String get exportToFile => 'Salva su file';

  @override
  String get networkSend => 'Invia via Wi-Fi';

  @override
  String get networkReceive => 'Ricevi via Wi-Fi';

  @override
  String get networkSendHelp =>
      'Sull\'altro dispositivo, collegato alla stessa rete, apri questa pagina e scegli \"Ricevi via Wi-Fi\". Poi inserisci questi valori. Tieni aperta questa finestra.';

  @override
  String get networkReceiveHelp =>
      'Inserisci l\'indirizzo e il codice mostrati sull\'altro dispositivo.';

  @override
  String get networkAddress => 'Indirizzo';

  @override
  String get networkManyAddresses =>
      'Se il primo indirizzo non funziona, prova il successivo.';

  @override
  String get networkFieldRequired => 'Questo campo è obbligatorio';

  @override
  String get networkWaiting => 'In attesa dell\'altro dispositivo...';

  @override
  String get networkDelivered =>
      'Dati inviati. Completa l\'importazione sull\'altro dispositivo, poi chiudi questa finestra.';

  @override
  String get networkExpired =>
      'Tempo scaduto: chiudi questa finestra e ripeti l\'invio.';

  @override
  String get networkUnavailable =>
      'Nessuna rete locale trovata. Collega il dispositivo al Wi-Fi e riprova.';

  @override
  String get networkAddressInvalid =>
      'L\'indirizzo non è valido. Copialo come appare sull\'altro dispositivo.';

  @override
  String get networkUnreachable =>
      'L\'altro dispositivo non risponde. Controlla che siano sulla stessa rete, che la finestra sull\'altro dispositivo sia aperta e che nessun firewall blocchi la connessione.';

  @override
  String get updates => 'Aggiornamenti';

  @override
  String get updateAutomaticCheck =>
      'Controlla automaticamente gli aggiornamenti';

  @override
  String get updateAutomaticCheckHelp =>
      'Una volta al giorno l\'app chiede a GitHub qual è l\'ultima versione. Non viene inviato nessun dato personale.';

  @override
  String updateInstalledVersion(String version) {
    return 'Versione installata: $version';
  }

  @override
  String get updateCheckNow => 'Controlla ora';

  @override
  String get updateNotFound => 'L\'app è aggiornata';

  @override
  String get updateAvailable => 'Nuova versione disponibile';

  @override
  String updateVersions(String version, String installed) {
    return 'È disponibile la versione $version. Stai usando la $installed.';
  }

  @override
  String get updateInstallHelp =>
      'L\'app scarica l\'aggiornamento e fa un backup dei dati, poi Android chiede la conferma. Alla fine riapri l\'app.';

  @override
  String get updatePageHelp =>
      'La pagina di download si apre nel browser. Fai un backup prima di installare la nuova versione.';

  @override
  String get updateNotes => 'Novità';

  @override
  String get updateLater => 'Più tardi';

  @override
  String get updateInstall => 'Aggiorna';

  @override
  String get updateOpenPage => 'Apri la pagina di download';

  @override
  String updateDownloading(int percent) {
    return 'Download in corso: $percent%';
  }

  @override
  String get updateBackingUp => 'Backup dei dati in corso...';

  @override
  String get updateInstalling =>
      'Conferma l\'installazione nella finestra di Android, poi attendi: l\'app si chiude da sola.';

  @override
  String get updateUnreachable =>
      'GitHub non risponde. Controlla la connessione a internet e riprova.';

  @override
  String get updateDamaged =>
      'Il file scaricato non è quello pubblicato ed è stato eliminato. Riprova.';

  @override
  String get updateBackupFailed =>
      'Il backup non è riuscito, quindi non è stato installato nulla. Controlla la cartella dei backup nelle impostazioni.';

  @override
  String get updateCancelled => 'Installazione annullata o bloccata da Android';

  @override
  String updateFailed(String page) {
    return 'L\'aggiornamento non è stato installato. Riprova, oppure scaricalo da questa pagina: $page';
  }

  @override
  String updatePageFailed(String page) {
    return 'Il browser non si è aperto. Vai a questa pagina: $page';
  }

  @override
  String get updateSettingFailed => 'Impossibile salvare la scelta';

  @override
  String get recoveryTitle => 'Le tue note sono bloccate';

  @override
  String get recoveryHelp =>
      'L\'app non riesce a leggere la chiave del database. Succede se il portachiavi di sistema è bloccato o se è stato tolto il blocco schermo del telefono. Le note non sono state cancellate.';

  @override
  String get recoveryRetry => 'Riprova';

  @override
  String get recoveryRetryFailed => 'La chiave non è ancora disponibile';

  @override
  String get recoveryMasterPasswordHelp =>
      'Se riprovare non basta, inserisci la master password scelta durante la registrazione.';

  @override
  String get recoveryUnlock => 'Sblocca';

  @override
  String get recoveryWrongPassword => 'La master password non apre il database';

  @override
  String get recoveryFailed => 'Operazione non riuscita. Riprova.';

  @override
  String get recoveryStartOver => 'Ricomincia da capo';

  @override
  String get recoveryStartOverMessage =>
      'Dovrai registrarti di nuovo con un database vuoto. Poi potrai ripristinare un backup dalle impostazioni. Il database attuale non viene cancellato: viene spostato in un\'altra cartella.';

  @override
  String get recoveryScreenLockTitle => 'Serve il blocco schermo';

  @override
  String get recoveryScreenLockHelp =>
      'Android protegge la chiave delle note con il blocco schermo del telefono. Imposta un PIN, una sequenza o una password nelle impostazioni di Android, poi torna qui e riprova. Le note già salvate non sono state cancellate.';

  @override
  String get autoLock => 'Blocco automatico';

  @override
  String get autoLockHelp =>
      'Chiede la password dopo questo tempo senza usare l\'app';

  @override
  String get autoLockNever => 'Mai';

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get lockTitle => 'App bloccata';

  @override
  String get lockHelp =>
      'L\'app non è stata usata per un po\'. Inserisci la password dell\'account per riprendere da dove eri.';
}
