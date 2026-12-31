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

  static String m0(count) => "Téléchargements cassés (${count})";

  static String m1(country) => "${country} (automatique)";

  static String m2(count) =>
      "${count} pistes téléchargées ont été liées à nouveau.";

  static String m3(count) => "Chansons en double (${count})";

  static String m4(count) =>
      "${count} pistes téléchargées ont été trouvées dans ce dossier.";

  static String m5(count) => "${count} problèmes trouvés.";

  static String m6(count) => "Dossier local actualisé. ${count} chansons.";

  static String m7(count) =>
      "${count} pistes téléchargées ne se trouvent pas dans leur ancien dossier. Choisissez le dossier où se trouvent maintenant les fichiers, ou ignorez cette étape et téléchargez-les à nouveau plus tard.";

  static String m8(count) => "Fichiers locaux manquants (${count})";

  static String m9(country) => "Musique de ${country}";

  static String m10(country) =>
      "Afficher la musique de ${country} en premier sur l\'accueil";

  static String m11(source) => "Aucun résultat dans ${source}.";

  static String m12(source) =>
      "Aucun résultat avec ces filtres dans ${source}.";

  static String m13(count) => "Playlists avec chansons manquantes (${count})";

  static String m14(count) => "En attente (${count})";

  static String m15(count) => "Supprimer ${count} téléchargements cassés ?";

  static String m16(count) => "Supprimer ${count} téléchargements en double ?";

  static String m17(count, playlist) =>
      "Retirer ${count} chansons manquantes de « ${playlist} » ?";

  static String m18(playlist) =>
      "Retirer 1 chanson manquante de « ${playlist} » ?";

  static String m19(count) => "${count} téléchargements cassés supprimés.";

  static String m20(count) => "${count} téléchargements en double supprimés.";

  static String m21(count) => "Réessayer ${count} téléchargements échoués";

  static String m22(count) =>
      "Nouvelle tentative pour ${count} téléchargements échoués.";

  static String m23(count) => "${count} secondes";

  static String m24(count) => "${count} pistes";

  static String m25(source) => "Activez ${source} pour rechercher.";

  static String m26(count) =>
      "${Intl.plural(count, zero: 'Pas de Titres', one: '1 Titre', other: '${count} Titres')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("À propos"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Couleur d\'accent"),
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
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Noir AMOLED"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Toute durée"),
    "App_Folder": MessageLookupByLibrary.simpleMessage("Dossier Application"),
    "App_Theme": MessageLookupByLibrary.simpleMessage(
      "Thème de l\'application",
    ),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Thème"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Apparence"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artistes"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio et Lecture",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Lecture automatique de titres similaires",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Retour"),
    "Backup": MessageLookupByLibrary.simpleMessage("Sauvegarde"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde et Restauration",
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
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Sauvegarde effectuée avec succès à",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Cliquez ici pour désactiver l\'optimisation de la batterie afin que Gyawun fonctionne correctement.",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Optimisation de batterie détectée",
    ),
    "Broken_Downloads_Section": m0,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Rapport de bug"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage(
      "Offrez-moi un café",
    ),
    "Cancel": MessageLookupByLibrary.simpleMessage("Annuler"),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Vérifier à nouveau"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Vérifier les mises à jour",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Choisir le thème de l\'application",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Choisir le pays"),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Choisir un dossier"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Choisissez d’abord un dossier de musique local.",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Choisir le thème"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Effacer les recherches récentes",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage(
      "Effacer la recherche",
    ),
    "Close": MessageLookupByLibrary.simpleMessage("Fermer"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Confirmer"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "Êtes-vous sûr de vouloir les supprimer ?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Contenu"),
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
    "Country": MessageLookupByLibrary.simpleMessage("Pays"),
    "Country_Automatic": m1,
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
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Téléchargement en cours...",
    ),
    "Downloaded": MessageLookupByLibrary.simpleMessage("Téléchargé"),
    "Downloaded_Tracks_Linked_Again": m2,
    "Downloading": MessageLookupByLibrary.simpleMessage("Téléchargement"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Téléchargements"),
    "Duplicate_Songs_Section": m3,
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
    "Found_Downloaded_Files_Message": m4,
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Lecture sans coupure",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Aucune coupure entre les chansons. S’applique après redémarrage.",
    ),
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
    "High": MessageLookupByLibrary.simpleMessage("Haute"),
    "History": MessageLookupByLibrary.simpleMessage("Historique"),
    "Home": MessageLookupByLibrary.simpleMessage("Accueil"),
    "Import": MessageLookupByLibrary.simpleMessage("Importer"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "Importer une playlist",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("En cours"),
    "Issues_Found": m5,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "1 problème trouvé.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Langue"),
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
    "Local_Files": MessageLookupByLibrary.simpleMessage("Fichiers locaux"),
    "Local_Folder_Refreshed": m6,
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
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Migrer depuis Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Importer favoris, playlists, historique, paramètres et téléchargements d\'une sauvegarde Gyawun",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini lecteur"),
    "Missing_Downloaded_Files_Message": m7,
    "Missing_Local_Files_Section": m8,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Chanson locale manquante retirée.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Chansons manquantes retirées de la playlist.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Plus d’options"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Depuis Gyawun"),
    "Music_From_Country": m9,
    "Music_From_Country_First": m10,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Afficher la musique de votre pays en premier sur l\'accueil",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Musique de mon pays en premier",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Nom"),
    "Next": MessageLookupByLibrary.simpleMessage("Suivant"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Suivant"),
    "No": MessageLookupByLibrary.simpleMessage("Non"),
    "No_File_Path": MessageLookupByLibrary.simpleMessage(
      "Aucun chemin de fichier.",
    ),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "Aucune connexion Internet",
    ),
    "No_Matches_In": m11,
    "No_Matches_With_Filters": m12,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "Aucun fichier téléchargé correspondant n\'a été trouvé.",
    ),
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "Aucune chanson hors ligne disponible",
    ),
    "Not_Now": MessageLookupByLibrary.simpleMessage("Pas maintenant"),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Lecture en cours"),
    "Off": MessageLookupByLibrary.simpleMessage("Désactivé"),
    "On": MessageLookupByLibrary.simpleMessage("Activé"),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organisation"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Autres résultats"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Plus de 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pause"),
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
    "Play_Next": MessageLookupByLibrary.simpleMessage("Lire ensuite"),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historique de lecture supprimé",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Lecteur"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Playlist"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Nom de la playlist"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Playlist indisponible",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Playlists"),
    "Playlists_Missing_Songs_Section": m13,
    "Previous": MessageLookupByLibrary.simpleMessage("Précédent"),
    "Progress": MessageLookupByLibrary.simpleMessage("Progrès"),
    "Queued": MessageLookupByLibrary.simpleMessage("En attente"),
    "Queued_Count": m14,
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
    "Remove_Broken_Downloads_Confirm": m15,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Retirer la copie"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Supprimer 1 téléchargement en double ?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m16,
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
    "Remove_Missing_From_Playlist": m17,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "Retirer cette chanson locale manquante du cache ?",
    ),
    "Remove_Missing_One_From_Playlist": m18,
    "Removed_Broken_Downloads": m19,
    "Removed_Duplicate_Downloads": m20,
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
    "Retry_Failed_Downloads": m21,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Réessayer 1 téléchargement échoué",
    ),
    "Retrying_Failed_Downloads": m22,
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
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Recherchez dans les fichiers locaux, les téléchargements, le streaming et les serveurs distants.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Rechercher sur Gyawun",
    ),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historique de recherche supprimé",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage(
      "Paramètres de recherche",
    ),
    "Seconds_Count": m23,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Sélectionner la couleur d\'accent",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage(
      "Sélectionnez  la sauvegarde",
    ),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Choisir l’icône de la playlist",
    ),
    "Settings": MessageLookupByLibrary.simpleMessage("Paramètres"),
    "Share": MessageLookupByLibrary.simpleMessage("Partager"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Afficher moins"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Afficher plus"),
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
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Les titres commenceront bientôt à être diffusés.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Code Source"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Démarrer la radio"),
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
    "Top_Results": MessageLookupByLibrary.simpleMessage("Meilleurs résultats"),
    "Track_Count": m24,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 piste"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Traduire les paroles",
    ),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Activez une source pour rechercher.",
    ),
    "Turn_On_Source_Name": m25,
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
    "nSongs": m26,
  };
}
