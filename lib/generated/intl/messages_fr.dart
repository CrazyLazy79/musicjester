// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a fr locale. All the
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
  String get localeName => 'fr';

  static String m0(path) => "Déjà dans Téléchargements : ${path}";

  static String m1(path) => "Déjà dans Fichiers locaux : ${path}";

  static String m2(option) => "Sans filtre : ${option}";

  static String m3(count) => "Téléchargements cassés (${count})";

  static String m4(option) => "Choisir ${option}";

  static String m5(source) =>
      "Impossible de charger ${source}. Vérifiez votre connexion.";

  static String m6(option) => "Impossible de charger la liste : ${option}.";

  static String m7(country) => "${country} (automatique)";

  static String m8(count) =>
      "Téléchargement lancé. Déjà dans Téléchargements ou Fichiers locaux : ${count}";

  static String m9(count) =>
      "${count} pistes téléchargées ont été liées à nouveau.";

  static String m10(count) => "Chansons en double (${count})";

  static String m11(label) => "Filtrer par ${label}";

  static String m12(count) =>
      "${count} pistes téléchargées ont été trouvées dans ce dossier.";

  static String m13(count) => "${count} problèmes trouvés.";

  static String m14(count) => "Dossier local actualisé. ${count} chansons.";

  static String m15(count) =>
      "${Intl.plural(count, zero: 'Aucune correspondance', one: '1 correspondance', other: '${count} correspondances')}";

  static String m16(count) =>
      "${count} pistes téléchargées ne se trouvent pas dans leur ancien dossier. Choisissez le dossier où se trouvent maintenant les fichiers, ou ignorez cette étape et téléchargez-les à nouveau plus tard.";

  static String m17(count) => "Fichiers locaux manquants (${count})";

  static String m18(country) => "Musique de ${country}";

  static String m19(country) =>
      "Afficher la musique de ${country} en premier sur l\'accueil";

  static String m20(source) => "Aucun résultat dans ${source}.";

  static String m21(source) =>
      "Aucun résultat avec ces filtres dans ${source}.";

  static String m22(count) =>
      "Aucun nouveau téléchargement. Déjà dans Téléchargements ou Fichiers locaux : ${count}";

  static String m23(query) => "Aucun titre ne correspond à « ${query} ».";

  static String m24(count) => "Playlists avec chansons manquantes (${count})";

  static String m25(count) => "En attente (${count})";

  static String m26(count) => "Supprimer ${count} téléchargements cassés ?";

  static String m27(count) => "Supprimer ${count} téléchargements en double ?";

  static String m28(count, playlist) =>
      "Retirer ${count} chansons manquantes de « ${playlist} » ?";

  static String m29(playlist) =>
      "Retirer 1 chanson manquante de « ${playlist} » ?";

  static String m30(count) => "${count} téléchargements cassés supprimés.";

  static String m31(count) => "${count} téléchargements en double supprimés.";

  static String m32(count) => "Réessayer ${count} téléchargements échoués";

  static String m33(count) =>
      "Nouvelle tentative pour ${count} téléchargements échoués.";

  static String m34(count) => "${count} secondes";

  static String m35(count) =>
      "${Intl.plural(count, zero: 'Aucun titre', one: '1 titre', other: '${count} titres')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'Aucun titre trouvé.', one: '1 titre trouvé.', other: '${count} titres trouvés.')}";

  static String m37(count) => "${count} pistes";

  static String m38(source) => "Activez ${source} pour rechercher.";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'Pas de Titres', one: '1 Titre', other: '${count} Titres')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("À propos"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Couleur d\'accent"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Ajouter un ID client",
    ),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "Ajouter aux favoris",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage(
      "Ajouter à la bibliothèque",
    ),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage(
      "Ajouter à une playlist",
    ),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage(
      "Ajouter à la file d\'attente",
    ),
    "Album": MessageLookupByLibrary.simpleMessage("Album"),
    "Albums": MessageLookupByLibrary.simpleMessage("Albums"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("Toutes les sources"),
    "All_Types": MessageLookupByLibrary.simpleMessage("Tous les types"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "Ce titre est déjà en cours de téléchargement dans Téléchargements.",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Noir AMOLED"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("Tous les pays"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("Tous les genres"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("Toutes les langues"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Toute durée"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage("Dossier Application"),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "Infos sur l’app, licence et liens",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage(
      "Thème de l\'application",
    ),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Thème"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Apparence"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artistes"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio et Lecture",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "Effets audio et lecture",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Lecture automatique de titres similaires",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Retour"),
    "Backup": MessageLookupByLibrary.simpleMessage("Sauvegarde"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde et Restauration",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde et stockage",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "Cette sauvegarde contient :",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "Les sauvegardes incluent les favoris, les playlists, l\'historique, les paramètres de recherche, la synchronisation des paroles et les données de téléchargement. Elles n\'incluent pas vos clés Last.fm ni le chemin de votre dossier d\'application. Après une restauration, les fichiers restent dans votre dossier actuel. Vous pouvez retrouver les téléchargements manquants en choisissant leur nouveau dossier.",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "Échec de la sauvegarde des données",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde, restauration et migration",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde effectuée avec succès à",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Cliquez ici pour désactiver l\'optimisation de la batterie afin que Gyawun fonctionne correctement.",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Optimisation de batterie détectée",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Rapport de bug"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage(
      "Offrez-moi un café",
    ),
    "Cancel": MessageLookupByLibrary.simpleMessage("Annuler"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "Changer le mode de répétition",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Vérifier à nouveau"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Vérifier les mises à jour",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Choisir le thème de l\'application",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Choisir le pays"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "Choisir la qualité du téléchargement",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Choisir un dossier"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("Choisir le genre"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage(
      "Choisir la langue",
    ),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Choisissez d’abord un dossier de musique local.",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Choisir la qualité du streaming",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Choisir le thème"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("Retirer le dossier"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Effacer les recherches récentes",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage(
      "Effacer la recherche",
    ),
    "Client_Id": MessageLookupByLibrary.simpleMessage("ID client"),
    "Close": MessageLookupByLibrary.simpleMessage("Fermer"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("Fermer le lecteur"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Confirmer"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir les supprimer ?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Contenu"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "Région du contenu, langue et qualité audio",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "Reprendre la lecture ?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("Contributeurs"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "Copié dans le presse-papiers",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "Impossible de vérifier la bibliothèque.",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "Impossible de terminer cette réparation.",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "Impossible de charger ce genre. Vérifiez votre connexion et réessayez.",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "Impossible de charger plus d’éléments.",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "Impossible de charger cette page. Vérifiez votre connexion et réessayez.",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "Impossible de charger les stations de radio. Vérifiez votre connexion.",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "Impossible de charger ce titre.",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "Impossible d’ouvrir VLC.",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "Impossible de lire ce titre.",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "Impossible d’analyser ce dossier.",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "Impossible de mettre à jour ce paramètre.",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("Pays"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("Créer"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage(
      "Créer une playlist",
    ),
    "Crossfade": MessageLookupByLibrary.simpleMessage("Fondu enchaîné"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "Estomper la fin d’une chanson et faire apparaître la suivante",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "Qualité du Téléchargement",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage(
      "Supprimer tous les titres",
    ),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Supprimer ces entrées des Téléchargements.",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir supprimer cet élément ?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Supprimer l\'historique de lecture",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Êtes-vous sûr de vouloir supprimer l\'historique de lecture ?",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "Supprimer la file enregistrée",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "Supprimer l\'historique de recherche",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Êtes-vous sûr de vouloir supprimer l\'historique de recherche ?",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage(
      "Suppression de titres...",
    ),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "Détecter mon pays automatiquement",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Utiliser la région de cet appareil pour le pays du contenu",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("Développeur"),
    "Donate": MessageLookupByLibrary.simpleMessage("Faire un don"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "Soutenez le développement de Gyawun",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("Terminé"),
    "Download": MessageLookupByLibrary.simpleMessage("Télécharger"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "Échec du téléchargement. Appuyez pour réessayer",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage(
      "Télécharger le titre",
    ),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Téléchargement en cours...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("Téléchargé"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("Téléchargement"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Téléchargements"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage(
      "Couleurs Dynamiques",
    ),
    "Edit": MessageLookupByLibrary.simpleMessage("Modifier"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage(
      "Modifier la playlist",
    ),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Activer l\'égaliseur",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Activer l\'historique de lecture",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "Activer l\'historique de recherche",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Saisir l\'identifiant du visiteur",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("Égaliseur"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "Quitter le mini lecteur",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("Favoris"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage(
      "Demande de fonctionnalité",
    ),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage(
      "Fichier introuvable",
    ),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "Filtrer par durée",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "Filtrer par source",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage("Filtrer par type"),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "Rechercher les fichiers téléchargés ?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("Musique gratuite"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Lecture sans coupure",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Aucune coupure entre les chansons. S’applique après redémarrage.",
    ),
    "General": MessageLookupByLibrary.simpleMessage("Général"),
    "Genre": MessageLookupByLibrary.simpleMessage("Genre"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage(
      "Accéder aux téléchargements",
    ),
    "Google_Account": MessageLookupByLibrary.simpleMessage("Compte Google"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "Échec du téléchargement.",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage(
          "Le fichier téléchargé est manquant.",
        ),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Le fichier est manquant.",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Le fichier local est manquant.",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage("Masquer les paroles"),
    "High": MessageLookupByLibrary.simpleMessage("Haute"),
    "History": MessageLookupByLibrary.simpleMessage("Historique"),
    "Home": MessageLookupByLibrary.simpleMessage("Accueil"),
    "Import": MessageLookupByLibrary.simpleMessage("Importer"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "Importer une playlist",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("En cours"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "1 problème trouvé.",
    ),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "Créez un ID client gratuit sur devportal.jamendo.com, puis collez-le ici.",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "ID client Jamendo",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo a besoin d’un ID client gratuit. Créez-en un sur devportal.jamendo.com, puis ajoutez-le ici.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Langue"),
    "Library": MessageLookupByLibrary.simpleMessage("Bibliothèque"),
    "Library_Health": MessageLookupByLibrary.simpleMessage(
      "Santé de la bibliothèque",
    ),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "Aucun fichier manquant, téléchargement cassé ou chanson en double n’a été trouvé.",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "Votre bibliothèque semble saine.",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("Lier les fichiers"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "Lier les fichiers correspondants ?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("Charger plus"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("Fichiers locaux"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Volume et Égaliseur",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage(
      "Amplificateur de Volume",
    ),
    "Low": MessageLookupByLibrary.simpleMessage("Basse"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage(
      "Fabriqué au Cachemire",
    ),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Migrer depuis Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Importer favoris, playlists, historique, paramètres et téléchargements d\'une sauvegarde Gyawun",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini lecteur"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Chanson locale manquante retirée.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Chansons manquantes retirées de la playlist.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Plus d’options"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Depuis Gyawun"),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Afficher la musique de votre pays en premier sur l\'accueil",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Musique de mon pays en premier",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Nom"),
    "Next": MessageLookupByLibrary.simpleMessage("Suivant"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("Titre suivant"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Suivant"),
    "No": MessageLookupByLibrary.simpleMessage("Non"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "Aucun fichier audio trouvé dans ce dossier.",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage(
      "Aucun chemin de fichier.",
    ),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "Aucune connexion Internet",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("Aucune parole"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "Aucun fichier téléchargé correspondant n\'a été trouvé.",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "Aucune chanson hors ligne disponible",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "Aucun titre trouvé pour cette recherche.",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "Aucune station trouvée avec ces filtres.",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "Vous êtes hors ligne. Aucune parole enregistrée pour ce titre.",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("Pas maintenant"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "Rien à afficher ici.",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Lecture en cours"),
    "Off": MessageLookupByLibrary.simpleMessage("Désactivé"),
    "On": MessageLookupByLibrary.simpleMessage("Activé"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage(
      "Ouverture dans VLC...",
    ),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organisation"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Autres résultats"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Plus de 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pause"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage(
      "Mettre le téléchargement en pause",
    ),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage("Payer avec UPI"),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage(
      "Modes de Paiement",
    ),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "Contenu Personnalisé",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("Lire"),
    "Play_All": MessageLookupByLibrary.simpleMessage("Tout lire"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("Tout lire"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "Lire les téléchargements d’abord",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "Utiliser une copie téléchargée si disponible. Économise des données mobiles.",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("Lire dans VLC"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("Lire ensuite"),
    "Playback": MessageLookupByLibrary.simpleMessage("Lecture"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "Lecture et téléchargement",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historique de lecture supprimé",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "Historique de lecture et de recherche",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Lecteur"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Playlist"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Nom de la playlist"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Playlist indisponible",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Playlists"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("Aperçu de 30 s"),
    "Previous": MessageLookupByLibrary.simpleMessage("Précédent"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("Titre précédent"),
    "Privacy": MessageLookupByLibrary.simpleMessage("Confidentialité"),
    "Progress": MessageLookupByLibrary.simpleMessage("Progrès"),
    "Queued": MessageLookupByLibrary.simpleMessage("En attente"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("Radio"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Recherches récentes",
    ),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage("Serveurs distants"),
    "Remove": MessageLookupByLibrary.simpleMessage("Supprimer"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir effacer tout l\'historique ?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Supprimer 1 téléchargement cassé ?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "Supprimer les téléchargements cassés",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Retirer la copie"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Supprimer 1 téléchargement en double ?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "Supprimer des favoris",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "Supprimer de la bibliothèque",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir le supprimer de YouTube Music ?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir le supprimer ?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage(
      "Retirer les manquants",
    ),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "Retirer cette chanson locale manquante du cache ?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "1 téléchargement cassé supprimé.",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "1 téléchargement en double supprimé.",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("Renommer"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage(
      "Renommer la playlist",
    ),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "Analyser à nouveau le dossier local",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Réinitialiser l\'identifiant du visiteur",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("Restauration"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Restaurer une sauvegarde Music Jester ou Gyawun",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "Restaurer cette sauvegarde ?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "Échec de la restauration des données",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restaurer les titres manquants",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "Données restaurées avec succès",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restauration des titres manquants...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage(
      "Reprendre le téléchargement",
    ),
    "Retry": MessageLookupByLibrary.simpleMessage("Réessayer"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Réessayer 1 téléchargement échoué",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Nouvelle tentative pour 1 téléchargement échoué.",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "Tournez votre appareil pour saisir du texte.",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("Enregistrer"),
    "Saved": MessageLookupByLibrary.simpleMessage("Enregistré"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage(
      "Files d’attente enregistrées",
    ),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "Reprendre ou supprimer les files d’attente de lecture enregistrées",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "Enregistrer les titres lus",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("Rechercher"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Recherchez dans les fichiers locaux, les téléchargements, le streaming et les serveurs distants.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Rechercher sur Gyawun",
    ),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historique de recherche supprimé",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "Rechercher des titres, artistes ou genres",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage(
      "Paramètres de recherche",
    ),
    "Search_Songs": MessageLookupByLibrary.simpleMessage(
      "Rechercher des titres",
    ),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Sélectionner la couleur d\'accent",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage(
      "Sélectionnez  la sauvegarde",
    ),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Choisir l’icône de la playlist",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("Services"),
    "Settings": MessageLookupByLibrary.simpleMessage("Paramètres"),
    "Share": MessageLookupByLibrary.simpleMessage("Partager"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Afficher moins"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage("Afficher les paroles"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Afficher plus"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage(
      "Afficher la file d’attente",
    ),
    "Shuffle": MessageLookupByLibrary.simpleMessage("Aléatoire"),
    "Skip": MessageLookupByLibrary.simpleMessage("Ignorer"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("Ignorer le Silence"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "Ignoré hors ligne.",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage("Minuterie de Sommeil"),
    "Song_History": MessageLookupByLibrary.simpleMessage(
      "Historique des chansons",
    ),
    "Songs": MessageLookupByLibrary.simpleMessage("Titres"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Les titres commenceront bientôt à être diffusés.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Code Source"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Démarrer la radio"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "Stockage et confidentialité",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Qualité du Streaming",
    ),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("Abonnements"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "Soutenez-moi sur Ko-fi",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("Telegram"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("Mode sombre"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("Vert Jester"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("Mode clair"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage("Bleu nuit"),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("Thème"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("Rose"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("Violet royal"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage(
      "Orange coucher de soleil",
    ),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "Par défaut du système",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "Thèmes, disposition et style visuel",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("Meilleurs résultats"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 piste"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Traduire les paroles",
    ),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Activez une source pour rechercher.",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("Moins de 3 min"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("Titre inconnu"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "Mettre à jour la liste des chansons locales.",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("Version"),
    "Videos": MessageLookupByLibrary.simpleMessage("Vidéos"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Lisez une chanson pour voir l’égaliseur.",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Identifiant du Visiteur",
    ),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("Effet fenêtre"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YouTube Music"),
    "Yes": MessageLookupByLibrary.simpleMessage("Oui"),
    "nSongs": m39,
  };
}
