// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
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
  String get localeName => 'en';

  static String m0(path) => "Already in Downloads: ${path}";

  static String m1(path) => "Already in Local files: ${path}";

  static String m2(option) => "Any ${option}";

  static String m3(count) => "Broken downloads (${count})";

  static String m4(option) => "Choose ${option}";

  static String m5(source) =>
      "Could not load ${source}. Check your connection.";

  static String m6(option) => "Could not load ${option} list.";

  static String m7(country) => "${country} (automatic)";

  static String m8(count) =>
      "Download started. Already in Downloads or Local files: ${count}";

  static String m9(count) => "${count} downloaded tracks linked again.";

  static String m10(count) => "Duplicate songs (${count})";

  static String m11(label) => "Filter by ${label}";

  static String m12(count) =>
      "${count} downloaded tracks were found in that folder.";

  static String m13(count) => "${count} issues found.";

  static String m14(count) => "Local folder refreshed. ${count} songs.";

  static String m15(count) =>
      "${Intl.plural(count, zero: '0 matches', one: '1 match', other: '${count} matches')}";

  static String m16(count) =>
      "${count} downloaded tracks are not in their old folder. Choose the folder where the files are now, or skip this step and download them again later.";

  static String m17(count) => "Missing local files (${count})";

  static String m18(country) => "Music from ${country}";

  static String m19(country) => "Show music from ${country} first on Home";

  static String m20(source) => "No matches in ${source}.";

  static String m21(source) => "No matches with these filters in ${source}.";

  static String m22(count) =>
      "No new downloads. Already in Downloads or Local files: ${count}";

  static String m23(query) => "No songs match \"${query}\".";

  static String m24(count) => "Playlists with missing songs (${count})";

  static String m25(count) => "Queued (${count})";

  static String m26(count) => "Remove ${count} broken downloads?";

  static String m27(count) => "Remove ${count} duplicate downloads?";

  static String m28(count, playlist) =>
      "Remove ${count} missing songs from \"${playlist}\"?";

  static String m29(playlist) => "Remove 1 missing song from \"${playlist}\"?";

  static String m30(count) => "${count} broken downloads removed.";

  static String m31(count) => "${count} duplicate downloads removed.";

  static String m32(count) => "Retry ${count} failed downloads";

  static String m33(count) => "Retrying ${count} failed downloads.";

  static String m34(count) => "${count} seconds";

  static String m35(count) =>
      "${Intl.plural(count, zero: '0 songs', one: '1 song', other: '${count} songs')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'No songs found.', one: '1 song found.', other: '${count} songs found.')}";

  static String m37(count) => "${count} tracks";

  static String m38(source) => "Turn on ${source} to search.";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'No Songs', one: '1 Song', other: '${count} Songs')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("About"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Accent Color"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage("Add client ID"),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "Add To Favourites",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage("Add To Library"),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage("Add To Playlist"),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage("Add To Queue"),
    "Album": MessageLookupByLibrary.simpleMessage("Album"),
    "Albums": MessageLookupByLibrary.simpleMessage("Albums"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("All sources"),
    "All_Types": MessageLookupByLibrary.simpleMessage("All types"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "This song is already downloading in Downloads.",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Amoled Black"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("Any country"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("Any genre"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("Any language"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Any length"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage("App Folder"),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "App info, license & links",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("App Theme"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Theme"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Appearence"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artists"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio and Playback",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio effects & playback",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Autoplay Similar Songs",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Back"),
    "Backup": MessageLookupByLibrary.simpleMessage("Backup"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Backup and Restore",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "Backup and storage",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "This backup contains:",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "Backups include favourites, playlists, history, search settings, lyrics timing and download records. They do not include your Last.fm keys or your app folder path. After a restore, files stay in your current folder. You can find missing downloads again by choosing their new folder.",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "Failed to back up Data",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "Backup, restore, and migrate",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Backed up successfully at",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Click here disable battery optimisation for Music Jester to work properly",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Battery Optimisation Detected",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Bug Report"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage("Buy me a Coffee"),
    "Cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "Change repeat mode",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Check again"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Check for Update",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Choose App Theme",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Choose Country"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "Choose Downloading Quality",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Choose folder"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("Choose Genre"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage("Choose Language"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Choose a local music folder first.",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Choose Streaming Quality",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Choose Theme"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("Clear folder"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Clear recent searches",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("Clear search"),
    "Client_Id": MessageLookupByLibrary.simpleMessage("Client ID"),
    "Close": MessageLookupByLibrary.simpleMessage("Close"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("Close player"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to delete them?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Content"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "Content region, language, audio quality",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "Continue playback?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("Contributors"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "Copied to Clipboard",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "Could not check the library.",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "Could not finish this repair.",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "Could not load this genre. Check your connection and try again.",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "Could not load more items.",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "Could not load this page. Check your connection and try again.",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "Could not load radio stations. Check your connection.",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "Could not load this song.",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "Could not open VLC.",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "Could not play this track.",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "Could not scan this folder.",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "Could not update this setting.",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("Country"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("Create"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage("Create Playlist"),
    "Crossfade": MessageLookupByLibrary.simpleMessage("Crossfade"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "Fade out the end of a song and fade in the next one",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "Download Quality",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage(
      "Delete All Songs",
    ),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Delete these entries from Downloads.",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to delete this item?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Delete Playback History",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Are you sure you want to delete Playback History.",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "Delete saved queue",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "Delete Search History",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Are you sure you want to delete Search History.",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage("Deleting Songs..."),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "Detect my country automatically",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Use this device\'s region for the content country",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("Developer"),
    "Donate": MessageLookupByLibrary.simpleMessage("Donate"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "Support the development of Gyawun",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("Done"),
    "Download": MessageLookupByLibrary.simpleMessage("Download"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "Download failed. Tap to try again",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage("Download song"),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Download started...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("Downloaded"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("Downloading"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Downloads"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage("Dynamic Colors"),
    "Edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage("Edit Playlist"),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Enable Equalizer",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Enable Playback History",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "Enable Search History",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Enter Visitor Id",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("Equalizer"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "Exit mini player",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("Favourites"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage("Feature Request"),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage("File not found"),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "Filter by length",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "Filter by source",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage(
      "Filter by result type",
    ),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "Find downloaded files?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("Free music"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Gapless playback",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "No gap between songs. Applies after restart.",
    ),
    "General": MessageLookupByLibrary.simpleMessage("General"),
    "Genre": MessageLookupByLibrary.simpleMessage("Genre"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage("Go to Downloads"),
    "Google_Account": MessageLookupByLibrary.simpleMessage("Google Account"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("Music Jester"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "Download failed.",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage("Downloaded file is missing."),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "File is missing.",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Local file is missing.",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage("Hide lyrics"),
    "High": MessageLookupByLibrary.simpleMessage("High"),
    "History": MessageLookupByLibrary.simpleMessage("History"),
    "Home": MessageLookupByLibrary.simpleMessage("Home"),
    "Import": MessageLookupByLibrary.simpleMessage("Import"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage("Import Playlist"),
    "In_Progress": MessageLookupByLibrary.simpleMessage("In Progress"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage("1 issue found."),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "Create a free client ID at devportal.jamendo.com, then paste it here.",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "Jamendo client ID",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo needs a free client ID. Create one at devportal.jamendo.com, then add it here.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Language"),
    "Library": MessageLookupByLibrary.simpleMessage("Library"),
    "Library_Health": MessageLookupByLibrary.simpleMessage("Library health"),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "No missing files, broken downloads or duplicate songs were found.",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "Your library looks healthy.",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("Link files"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "Link matching files?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("Load More"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("Local files"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Loudness And Equalizer",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage(
      "Loudness Enhancer",
    ),
    "Low": MessageLookupByLibrary.simpleMessage("Low"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage("Made in Kashmir"),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Migrate from Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Import favourites, playlists, history, settings and downloads from a Gyawun backup",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini player"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Missing local song removed.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Missing songs removed from playlist.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("More options"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("From Gyawun"),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Show music from your country first on Home",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Music from my country first",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Name"),
    "Next": MessageLookupByLibrary.simpleMessage("Next"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("Next song"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Next Up"),
    "No": MessageLookupByLibrary.simpleMessage("No"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "No audio files found in this folder.",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage("No file path."),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "No Internet Connection",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("No Lyrics"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "No matching downloaded files were found.",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "No offline songs available",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "No songs found for this search.",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "No stations found for these filters.",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "You are offline. No saved lyrics for this song.",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("Not now"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "Nothing to show here.",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Now playing"),
    "Off": MessageLookupByLibrary.simpleMessage("Off"),
    "On": MessageLookupByLibrary.simpleMessage("On"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage("Opening in VLC..."),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organisation"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Other Results"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Over 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pause"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage("Pause download"),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage("Pay with UPI"),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage("Payment Methods"),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "Personalised Content",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("Play"),
    "Play_All": MessageLookupByLibrary.simpleMessage("Play All"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("Play all"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "Play from downloads first",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "Use a downloaded copy when available. Saves mobile data.",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("Play in VLC"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("Play Next"),
    "Playback": MessageLookupByLibrary.simpleMessage("Playback"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "Playback & download",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Playback History Deleted",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "Playback & search history",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Player"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Playlist"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Playlist Name"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Playlist not available",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Playlists"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("30s preview"),
    "Previous": MessageLookupByLibrary.simpleMessage("Previous"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("Previous song"),
    "Privacy": MessageLookupByLibrary.simpleMessage("Privacy"),
    "Progress": MessageLookupByLibrary.simpleMessage("Progress"),
    "Queued": MessageLookupByLibrary.simpleMessage("Queued"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("Radio"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage("Recent searches"),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage("Remote servers"),
    "Remove": MessageLookupByLibrary.simpleMessage("Remove"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to clear all history?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Remove 1 broken download?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "Remove broken downloads",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Remove copy"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "Remove 1 duplicate download?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "Remove From Favourites",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "Remove From Library",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to remove it from YTMusic?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to remove it?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage("Remove missing"),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "Remove this missing local song from the cache?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "1 broken download removed.",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "1 duplicate download removed.",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("Rename"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage("Rename Playlist"),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "Rescan local folder",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Reset Visitor Id",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("Restore"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Restore a Music Jester or Gyawun backup",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "Restore this backup?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "Failed to restore Data",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restore Missing Songs",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "Data successfully restored",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restoring Missing Songs...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage("Resume download"),
    "Retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Retry 1 failed download",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Retrying 1 failed download.",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "Rotate your device to type.",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("Save"),
    "Saved": MessageLookupByLibrary.simpleMessage("Saved"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage("Saved queues"),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "Continue or delete saved playback queues",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "Scrobble played tracks",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("Search"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Search local files, downloads, streaming and remote servers.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Search Music Jester",
    ),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Search History Deleted",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "Search songs, artists or genres",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage("Search Settings"),
    "Search_Songs": MessageLookupByLibrary.simpleMessage("Search songs"),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Select Accent Color",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage("Select Backup"),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Select Playlist Icon",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("Services"),
    "Settings": MessageLookupByLibrary.simpleMessage("Settings"),
    "Share": MessageLookupByLibrary.simpleMessage("Share"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Show Less"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage("Show lyrics"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Show More"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage("Show queue"),
    "Shuffle": MessageLookupByLibrary.simpleMessage("Shuffle"),
    "Skip": MessageLookupByLibrary.simpleMessage("Skip"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("Skip Silence"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "Skipped while offline.",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage("Sleep Timer"),
    "Song_History": MessageLookupByLibrary.simpleMessage("Song History"),
    "Songs": MessageLookupByLibrary.simpleMessage("Songs"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Songs will start playing soon.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Source Code"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Start Radio"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "Storage & Privacy",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Streaming Quality",
    ),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("Subscriptions"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "Support me on Ko-fi",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("Telegram"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("Dark Mode"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("Jester Green"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("Light Mode"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage(
      "Midnight Blue",
    ),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("Theme Mode"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("Rose Pink"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("Royal Violet"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage(
      "Sunset Orange",
    ),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "System Default",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "Themes, layout, and visual style",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("Top Results"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 track"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Translate Lyrics",
    ),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Turn on a source to search.",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("Under 3 min"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("Unknown title"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "Update the local song list.",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("Version"),
    "Videos": MessageLookupByLibrary.simpleMessage("Videos"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Play a song to see the equalizer.",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage("Visitor Id"),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("Window Effect"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YTMusic"),
    "Yes": MessageLookupByLibrary.simpleMessage("Yes"),
    "nSongs": m39,
  };
}
