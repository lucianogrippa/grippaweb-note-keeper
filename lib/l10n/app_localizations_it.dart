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
}
