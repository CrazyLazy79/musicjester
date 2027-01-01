// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a it locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'it';

  static String m0(path) => "Già in Download: ${path}";

  static String m1(path) => "Già in File locali: ${path}";

  static String m2(option) => "Qualsiasi ${option}";

  static String m3(count) => "Download danneggiati (${count})";

  static String m4(option) => "Scegli ${option}";

  static String m5(source) =>
      "Impossibile caricare ${source}. Controlla la connessione.";

  static String m6(option) => "Impossibile caricare l’elenco (${option}).";

  static String m7(country) => "${country} (automatico)";

  static String m8(count) =>
      "Download avviato. Già in Download o File locali: ${count}";

  static String m9(count) => "${count} brani scaricati sono stati ricollegati.";

  static String m10(count) => "Brani duplicati (${count})";

  static String m11(label) => "Filtra per ${label}";

  static String m12(count) =>
      "${count} brani scaricati sono stati trovati in quella cartella.";

  static String m13(count) => "Trovati ${count} problemi.";

  static String m14(count) => "Cartella locale aggiornata. ${count} brani.";

  static String m15(count) =>
      "${Intl.plural(count, zero: '0 corrispondenze', one: '1 corrispondenza', other: '${count} corrispondenze')}";

  static String m16(count) =>
      "${count} brani scaricati non sono più nella vecchia cartella. Scegli la cartella in cui si trovano ora i file oppure salta questo passaggio e scaricali di nuovo più tardi.";

  static String m17(count) => "File locali mancanti (${count})";

  static String m18(country) => "Musica di ${country}";

  static String m19(country) =>
      "Mostra per prima la musica di ${country} nella schermata iniziale";

  static String m20(source) => "Nessun risultato in ${source}.";

  static String m21(source) =>
      "Nessun risultato con questi filtri in ${source}.";

  static String m22(count) =>
      "Nessun nuovo download. Già in Download o File locali: ${count}";

  static String m23(query) => "Nessun brano corrisponde a \"${query}\".";

  static String m24(count) => "Playlist con brani mancanti (${count})";

  static String m25(count) => "In coda (${count})";

  static String m26(count) => "Rimuovere ${count} download danneggiati?";

  static String m27(count) => "Rimuovere ${count} download duplicati?";

  static String m28(count, playlist) =>
      "Rimuovere ${count} brani mancanti da \"${playlist}\"?";

  static String m29(playlist) =>
      "Rimuovere 1 brano mancante da \"${playlist}\"?";

  static String m30(count) => "${count} download danneggiati rimossi.";

  static String m31(count) => "${count} download duplicati rimossi.";

  static String m32(count) => "Riprova ${count} download non riusciti";

  static String m33(count) =>
      "Nuovo tentativo per ${count} download non riusciti.";

  static String m34(count) => "${count} secondi";

  static String m35(count) =>
      "${Intl.plural(count, zero: '0 brani', one: '1 brano', other: '${count} brani')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'Nessun brano trovato.', one: '1 brano trovato.', other: '${count} brani trovati.')}";

  static String m37(count) => "${count} brani";

  static String m38(source) => "Attiva ${source} per cercare.";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'Nessun brano', one: '1 brano', other: '${count} brani')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("Informazioni"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Colore accento"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage("Aggiungi ID client"),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "Aggiungi ai preferiti",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage(
      "Aggiungi alla libreria",
    ),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage(
      "Aggiungi alla playlist",
    ),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage("Aggiungi alla coda"),
    "Album": MessageLookupByLibrary.simpleMessage("Album"),
    "Albums": MessageLookupByLibrary.simpleMessage("Album"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("Tutte le fonti"),
    "All_Types": MessageLookupByLibrary.simpleMessage("Tutti i tipi"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "Questo brano è già in download in Download.",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Nero AMOLED"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("Qualsiasi paese"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("Qualsiasi genere"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("Qualsiasi lingua"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Qualsiasi durata"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage("Cartella App"),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "Info app, licenza e link",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("Tema dell\'app"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Tema"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Aspetto"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artisti"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio e riproduzione",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "Effetti audio e riproduzione",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Riproduci automaticamente brani simili",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Indietro"),
    "Backup": MessageLookupByLibrary.simpleMessage("Backup"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Backup e ripristino",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "Backup e archiviazione",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "Questo backup contiene:",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "I backup includono preferiti, playlist, cronologia, impostazioni di ricerca, sincronizzazione dei testi e dati dei download. Non includono le chiavi Last.fm né il percorso della cartella dell\'app. Dopo il ripristino, i file restano nella cartella attuale. Puoi ritrovare i download mancanti scegliendo la nuova cartella.",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "Salvataggio dati non riuscito",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "Backup, ripristino e migrazione",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Salvataggio dati riuscito al percorso",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Clicca qui per disattivare l’ottimizzazione della batteria e permettere a Gyawun di funzionare correttamente",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Ottimizzazione batteria rilevata",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Segnala un bug"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage("Offrimi un caffè"),
    "Cancel": MessageLookupByLibrary.simpleMessage("Annulla"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "Cambia modalità di ripetizione",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Controlla di nuovo"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Verifica aggiornamenti",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Scegli il tema dell\'app",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Scegli paese"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "Scegli qualità download",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Scegli cartella"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("Scegli genere"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage("Scegli lingua"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Scegli prima una cartella di musica locale.",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Scegli qualità streaming",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Scegli tema"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("Rimuovi cartella"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Cancella ricerche recenti",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("Cancella ricerca"),
    "Client_Id": MessageLookupByLibrary.simpleMessage("ID client"),
    "Close": MessageLookupByLibrary.simpleMessage("Chiudi"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("Chiudi lettore"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Conferma"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "Sei sicuro di volerli eliminare?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Contenuti"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "Regione dei contenuti, lingua e qualità audio",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "Continuare la riproduzione?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("Collaboratori"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "Copiato negli appunti",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "Impossibile controllare la libreria.",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "Impossibile completare questa riparazione.",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "Impossibile caricare questo genere. Controlla la connessione e riprova.",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "Impossibile caricare altri elementi.",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "Impossibile caricare questa pagina. Controlla la connessione e riprova.",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "Impossibile caricare le stazioni radio. Controlla la connessione.",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "Impossibile caricare questo brano.",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "Impossibile aprire VLC.",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "Impossibile riprodurre questo brano.",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "Impossibile analizzare questa cartella.",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "Impossibile aggiornare questa impostazione.",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("Paese"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("Crea"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage("Crea playlist"),
    "Crossfade": MessageLookupByLibrary.simpleMessage("Dissolvenza incrociata"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "Dissolvi la fine di un brano e l’inizio del successivo",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "Qualità download",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage(
      "Elimina tutti i brani",
    ),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Elimina queste voci da Download.",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "Sei sicuro di voler eliminare questo elemento?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Elimina cronologia di riproduzione",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Sei sicuro di voler eliminare la cronologia di riproduzione?",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "Elimina coda salvata",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "Elimina cronologia di ricerca",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Sei sicuro di voler eliminare la cronologia di ricerca?",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage(
      "Eliminazione brani...",
    ),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "Rileva automaticamente il mio paese",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Usa la regione di questo dispositivo per il paese dei contenuti",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("Sviluppatore"),
    "Donate": MessageLookupByLibrary.simpleMessage("Dona"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "Supporta lo sviluppo di Gyawun",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("Fatto"),
    "Download": MessageLookupByLibrary.simpleMessage("Download"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "Download non riuscito. Tocca per riprovare",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage("Scarica brano"),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Download avviato...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("Scaricato"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("In download"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Download"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage("Colori dinamici"),
    "Edit": MessageLookupByLibrary.simpleMessage("Modifica"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage("Modifica Playlist"),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Abilita equalizzatore",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Abilita cronologia di riproduzione",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "Abilita cronologia di ricerca",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Inserisci Visitor ID",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("Equalizzatore"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "Esci dal mini lettore",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("Preferiti"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage(
      "Richiesta funzionalità",
    ),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage("File non trovato"),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "Filtra per durata",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "Filtra per fonte",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage("Filtra per tipo"),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "Trovare i file scaricati?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("Musica gratuita"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Riproduzione senza pause",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Nessuna pausa tra i brani. Si applica dopo il riavvio.",
    ),
    "General": MessageLookupByLibrary.simpleMessage("Generale"),
    "Genre": MessageLookupByLibrary.simpleMessage("Genere"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage("Vai a Download"),
    "Google_Account": MessageLookupByLibrary.simpleMessage("Account Google"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "Download non riuscito.",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage("Il file scaricato è mancante."),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Il file è mancante.",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Il file locale è mancante.",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage("Nascondi testo"),
    "High": MessageLookupByLibrary.simpleMessage("Alta"),
    "History": MessageLookupByLibrary.simpleMessage("Cronologia"),
    "Home": MessageLookupByLibrary.simpleMessage("Home"),
    "Import": MessageLookupByLibrary.simpleMessage("Importa"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage("Importa playlist"),
    "In_Progress": MessageLookupByLibrary.simpleMessage("In corso"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "Trovato 1 problema.",
    ),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "Crea un ID client gratuito su devportal.jamendo.com, poi incollalo qui.",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "ID client Jamendo",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo richiede un ID client gratuito. Creane uno su devportal.jamendo.com, poi aggiungilo qui.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Lingua"),
    "Library": MessageLookupByLibrary.simpleMessage("Libreria"),
    "Library_Health": MessageLookupByLibrary.simpleMessage(
      "Salute della libreria",
    ),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "Nessun file mancante, download danneggiato o brano duplicato trovato.",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "La tua libreria sembra in salute.",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("Collega i file"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "Collegare i file corrispondenti?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("Carica altro"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("File locali"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Volume ed equalizzatore",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage(
      "Amplificatore volume",
    ),
    "Low": MessageLookupByLibrary.simpleMessage("Bassa"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage(
      "Realizzato in Kashmir",
    ),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Importa da Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Importa preferiti, playlist, cronologia, impostazioni e dati dei download da un backup Gyawun",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini lettore"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Canzone locale mancante rimossa.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Brani mancanti rimossi dalla playlist.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Altre opzioni"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Da Gyawun"),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Mostra per prima la musica del tuo paese nella schermata iniziale",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Musica del mio paese per prima",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Nome"),
    "Next": MessageLookupByLibrary.simpleMessage("Avanti"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("Brano successivo"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Prossimo"),
    "No": MessageLookupByLibrary.simpleMessage("No"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "Nessun file audio trovato in questa cartella.",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage(
      "Nessun percorso file.",
    ),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "Nessuna Connessione Internet",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("Nessun testo"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "Non è stato trovato nessun file scaricato corrispondente.",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "Nessun brano scaricato",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "Nessun brano trovato per questa ricerca.",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "Nessuna stazione trovata con questi filtri.",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "Sei offline. Nessun testo salvato per questo brano.",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("Non ora"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "Niente da mostrare qui.",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("In riproduzione"),
    "Off": MessageLookupByLibrary.simpleMessage("Disattivo"),
    "On": MessageLookupByLibrary.simpleMessage("Attivo"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage(
      "Apertura in VLC...",
    ),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organizzazione"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Altri Risultati"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Oltre 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pausa"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage(
      "Metti in pausa il download",
    ),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage("Paga con UPI"),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage(
      "Metodi di pagamento",
    ),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "Contenuti personalizzati",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("Riproduci"),
    "Play_All": MessageLookupByLibrary.simpleMessage("Riproduci"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("Riproduci tutto"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "Riproduci prima i download",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "Usa una copia scaricata se disponibile. Risparmia dati mobili.",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("Riproduci in VLC"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("Riproduci dopo"),
    "Playback": MessageLookupByLibrary.simpleMessage("Riproduzione"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "Riproduzione e download",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Cronologia di riproduzione eliminata",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "Cronologia di riproduzione e ricerca",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Lettore"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Playlist"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Nome playlist"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Playlist non disponibile",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Playlist"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("Anteprima di 30 s"),
    "Previous": MessageLookupByLibrary.simpleMessage("Precedente"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("Brano precedente"),
    "Privacy": MessageLookupByLibrary.simpleMessage("Privacy"),
    "Progress": MessageLookupByLibrary.simpleMessage("Avanzamento"),
    "Queued": MessageLookupByLibrary.simpleMessage("In coda"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("Radio"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage("Ricerche recenti"),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage("Server remoti"),
    "Remove": MessageLookupByLibrary.simpleMessage("Rimuovi"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "Sei sicuro di voler cancellare tutta la cronologia?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Rimuovere 1 download danneggiato?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "Rimuovi download danneggiati",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Rimuovi copia"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Rimuovere 1 download duplicato?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "Rimuovi dai preferiti",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "Rimuovi dalla libreria",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "Sei sicuro di volerlo rimuovere da YTMusic?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "Sei sicuro di volerlo rimuovere?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage("Rimuovi mancanti"),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "Rimuovere questa canzone locale mancante dalla cache?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "1 download danneggiato rimosso.",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "1 download duplicato rimosso.",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("Rinomina"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage(
      "Rinomina playlist",
    ),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "Riscansiona cartella locale",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Reimposta Visitor ID",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("Ripristina"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Ripristina un backup Music Jester o Gyawun",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "Ripristinare questo backup?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "Ripristino dati non riuscito",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Ripristina brani mancanti",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "Ripristino dati riuscito",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Ripristino brani mancanti...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage(
      "Riprendi download",
    ),
    "Retry": MessageLookupByLibrary.simpleMessage("Riprova"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Riprova 1 download non riuscito",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Nuovo tentativo per 1 download non riuscito.",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "Ruota il dispositivo per scrivere.",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("Salva"),
    "Saved": MessageLookupByLibrary.simpleMessage("Salvati"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage("Code salvate"),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "Continua o elimina le code di riproduzione salvate",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "Registra i brani riprodotti",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("Cerca"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Cerca nei file locali, nei download, nello streaming e nei server remoti.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage("Cerca in Gyawun"),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Cronologia di ricerca eliminata",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "Cerca brani, artisti o generi",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage(
      "Impostazioni di ricerca",
    ),
    "Search_Songs": MessageLookupByLibrary.simpleMessage("Cerca brani"),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Scegli il colore accento",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage("Seleziona backup"),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Seleziona Icona Playlist",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("Servizi"),
    "Settings": MessageLookupByLibrary.simpleMessage("Impostazioni"),
    "Share": MessageLookupByLibrary.simpleMessage("Condividi"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Mostra meno"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage("Mostra testo"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Mostra di più"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage("Mostra coda"),
    "Shuffle": MessageLookupByLibrary.simpleMessage("Casuale"),
    "Skip": MessageLookupByLibrary.simpleMessage("Salta"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("Salta silenzi"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "Saltato offline.",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage("Timer di spegnimento"),
    "Song_History": MessageLookupByLibrary.simpleMessage(
      "Cronologia dei brani",
    ),
    "Songs": MessageLookupByLibrary.simpleMessage("Brani"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "La riproduzione dei brani inizierà a breve.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Codice sorgente"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Avvia radio"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "Archiviazione e privacy",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Qualità streaming",
    ),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("Iscrizioni"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "Supportami su Ko-fi",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("Telegram"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("Modalità scura"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("Verde Jester"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("Modalità chiara"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage(
      "Blu mezzanotte",
    ),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("Tema"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("Rosa"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("Viola reale"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage(
      "Arancione tramonto",
    ),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "Predefinito di sistema",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "Temi, layout e stile visivo",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("Risultati Principali"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 brano"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage("Traduci testi"),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Attiva una fonte per cercare.",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("Meno di 3 min"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("Titolo sconosciuto"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "Aggiorna l’elenco dei brani locali.",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("Versione"),
    "Videos": MessageLookupByLibrary.simpleMessage("Video"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Riproduci un brano per vedere l\'equalizzatore.",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage("Visitor ID"),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("Effetto finestra"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YTMusic"),
    "Yes": MessageLookupByLibrary.simpleMessage("Sì"),
    "nSongs": m39,
  };
}
