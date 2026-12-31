// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Music Jester`
  String get Gyawun {
    return Intl.message('Music Jester', name: 'Gyawun', desc: '', args: []);
  }

  /// `Next Up`
  String get Next_Up {
    return Intl.message('Next Up', name: 'Next_Up', desc: '', args: []);
  }

  /// `Shuffle`
  String get Shuffle {
    return Intl.message('Shuffle', name: 'Shuffle', desc: '', args: []);
  }

  /// `Home`
  String get Home {
    return Intl.message('Home', name: 'Home', desc: '', args: []);
  }

  /// `Saved`
  String get Saved {
    return Intl.message('Saved', name: 'Saved', desc: '', args: []);
  }

  /// `YTMusic`
  String get YTMusic {
    return Intl.message('YTMusic', name: 'YTMusic', desc: '', args: []);
  }

  /// `Settings`
  String get Settings {
    return Intl.message('Settings', name: 'Settings', desc: '', args: []);
  }

  /// `Search Music Jester`
  String get Search_Gyawun {
    return Intl.message(
      'Search Music Jester',
      name: 'Search_Gyawun',
      desc: '',
      args: [],
    );
  }

  /// `Favourites`
  String get Favourites {
    return Intl.message('Favourites', name: 'Favourites', desc: '', args: []);
  }

  /// `Downloads`
  String get Downloads {
    return Intl.message('Downloads', name: 'Downloads', desc: '', args: []);
  }

  /// `History`
  String get History {
    return Intl.message('History', name: 'History', desc: '', args: []);
  }

  /// `{count, plural, =0{No Songs} =1{1 Song} other{{count} Songs}}`
  String nSongs(num count) {
    return Intl.plural(
      count,
      zero: 'No Songs',
      one: '1 Song',
      other: '$count Songs',
      name: 'nSongs',
      desc: 'Number of songs',
      args: [count],
    );
  }

  /// `Songs`
  String get Songs {
    return Intl.message('Songs', name: 'Songs', desc: '', args: []);
  }

  /// `Albums`
  String get Albums {
    return Intl.message('Albums', name: 'Albums', desc: '', args: []);
  }

  /// `Playlists`
  String get Playlists {
    return Intl.message('Playlists', name: 'Playlists', desc: '', args: []);
  }

  /// `Artists`
  String get Artists {
    return Intl.message('Artists', name: 'Artists', desc: '', args: []);
  }

  /// `Subscriptions`
  String get Subscriptions {
    return Intl.message(
      'Subscriptions',
      name: 'Subscriptions',
      desc: '',
      args: [],
    );
  }

  /// `Search Settings`
  String get Search_Settings {
    return Intl.message(
      'Search Settings',
      name: 'Search_Settings',
      desc: '',
      args: [],
    );
  }

  /// `Battery Optimisation Detected`
  String get Battery_Optimisation_title {
    return Intl.message(
      'Battery Optimisation Detected',
      name: 'Battery_Optimisation_title',
      desc: '',
      args: [],
    );
  }

  /// `Click here disable battery optimisation for Music Jester to work properly`
  String get Battery_Optimisation_message {
    return Intl.message(
      'Click here disable battery optimisation for Music Jester to work properly',
      name: 'Battery_Optimisation_message',
      desc: '',
      args: [],
    );
  }

  /// `Donate`
  String get Donate {
    return Intl.message('Donate', name: 'Donate', desc: '', args: []);
  }

  /// `Support the development of Gyawun`
  String get Donate_Message {
    return Intl.message(
      'Support the development of Gyawun',
      name: 'Donate_Message',
      desc: '',
      args: [],
    );
  }

  /// `Payment Methods`
  String get Payment_Methods {
    return Intl.message(
      'Payment Methods',
      name: 'Payment_Methods',
      desc: '',
      args: [],
    );
  }

  /// `Pay with UPI`
  String get Pay_With_UPI {
    return Intl.message(
      'Pay with UPI',
      name: 'Pay_With_UPI',
      desc: '',
      args: [],
    );
  }

  /// `Support me on Ko-fi`
  String get Support_Me_On_Kofi {
    return Intl.message(
      'Support me on Ko-fi',
      name: 'Support_Me_On_Kofi',
      desc: '',
      args: [],
    );
  }

  /// `Buy me a Coffee`
  String get Buy_Me_A_Coffee {
    return Intl.message(
      'Buy me a Coffee',
      name: 'Buy_Me_A_Coffee',
      desc: '',
      args: [],
    );
  }

  /// `Google Account`
  String get Google_Account {
    return Intl.message(
      'Google Account',
      name: 'Google_Account',
      desc: '',
      args: [],
    );
  }

  /// `Appearence`
  String get Appearence {
    return Intl.message('Appearence', name: 'Appearence', desc: '', args: []);
  }

  /// `Theme Mode`
  String get Theme_Mode {
    return Intl.message('Theme Mode', name: 'Theme_Mode', desc: '', args: []);
  }

  /// `Window Effect`
  String get Window_Effect {
    return Intl.message(
      'Window Effect',
      name: 'Window_Effect',
      desc: '',
      args: [],
    );
  }

  /// `Dynamic Colors`
  String get Dynamic_Colors {
    return Intl.message(
      'Dynamic Colors',
      name: 'Dynamic_Colors',
      desc: '',
      args: [],
    );
  }

  /// `Content`
  String get Content {
    return Intl.message('Content', name: 'Content', desc: '', args: []);
  }

  /// `Country`
  String get Country {
    return Intl.message('Country', name: 'Country', desc: '', args: []);
  }

  /// `Language`
  String get Language {
    return Intl.message('Language', name: 'Language', desc: '', args: []);
  }

  /// `Translate Lyrics`
  String get Translate_Lyrics {
    return Intl.message(
      'Translate Lyrics',
      name: 'Translate_Lyrics',
      desc: '',
      args: [],
    );
  }

  /// `Autoplay Similar Songs`
  String get Autofetch_Songs {
    return Intl.message(
      'Autoplay Similar Songs',
      name: 'Autofetch_Songs',
      desc: '',
      args: [],
    );
  }

  /// `Personalised Content`
  String get Personalised_Content {
    return Intl.message(
      'Personalised Content',
      name: 'Personalised_Content',
      desc: '',
      args: [],
    );
  }

  /// `Enter Visitor Id`
  String get Enter_Visitor_Id {
    return Intl.message(
      'Enter Visitor Id',
      name: 'Enter_Visitor_Id',
      desc: '',
      args: [],
    );
  }

  /// `Visitor Id`
  String get Visitor_Id {
    return Intl.message('Visitor Id', name: 'Visitor_Id', desc: '', args: []);
  }

  /// `Reset Visitor Id`
  String get Reset_Visitor_Id {
    return Intl.message(
      'Reset Visitor Id',
      name: 'Reset_Visitor_Id',
      desc: '',
      args: [],
    );
  }

  /// `Audio and Playback`
  String get Audio_And_Playback {
    return Intl.message(
      'Audio and Playback',
      name: 'Audio_And_Playback',
      desc: '',
      args: [],
    );
  }

  /// `Loudness And Equalizer`
  String get Loudness_And_Equalizer {
    return Intl.message(
      'Loudness And Equalizer',
      name: 'Loudness_And_Equalizer',
      desc: '',
      args: [],
    );
  }

  /// `Loudness Enhancer`
  String get Loudness_Enhancer {
    return Intl.message(
      'Loudness Enhancer',
      name: 'Loudness_Enhancer',
      desc: '',
      args: [],
    );
  }

  /// `Enable Equalizer`
  String get Enable_Equalizer {
    return Intl.message(
      'Enable Equalizer',
      name: 'Enable_Equalizer',
      desc: '',
      args: [],
    );
  }

  /// `Streaming Quality`
  String get Streaming_Quality {
    return Intl.message(
      'Streaming Quality',
      name: 'Streaming_Quality',
      desc: '',
      args: [],
    );
  }

  /// `Download Quality`
  String get DOwnload_Quality {
    return Intl.message(
      'Download Quality',
      name: 'DOwnload_Quality',
      desc: '',
      args: [],
    );
  }

  /// `App Folder`
  String get App_Folder {
    return Intl.message('App Folder', name: 'App_Folder', desc: '', args: []);
  }

  /// `Skip Silence`
  String get Skip_Silence {
    return Intl.message(
      'Skip Silence',
      name: 'Skip_Silence',
      desc: '',
      args: [],
    );
  }

  /// `Enable Playback History`
  String get Enable_Playback_History {
    return Intl.message(
      'Enable Playback History',
      name: 'Enable_Playback_History',
      desc: '',
      args: [],
    );
  }

  /// `Delete Playback History`
  String get Delete_Playback_History {
    return Intl.message(
      'Delete Playback History',
      name: 'Delete_Playback_History',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to delete Playback History.`
  String get Delete_Playback_History_Confirm_Message {
    return Intl.message(
      'Are you sure you want to delete Playback History.',
      name: 'Delete_Playback_History_Confirm_Message',
      desc: '',
      args: [],
    );
  }

  /// `Playback History Deleted`
  String get Playback_History_Deleted {
    return Intl.message(
      'Playback History Deleted',
      name: 'Playback_History_Deleted',
      desc: '',
      args: [],
    );
  }

  /// `Enable Search History`
  String get Enable_Search_History {
    return Intl.message(
      'Enable Search History',
      name: 'Enable_Search_History',
      desc: '',
      args: [],
    );
  }

  /// `Delete Search History`
  String get Delete_Search_History {
    return Intl.message(
      'Delete Search History',
      name: 'Delete_Search_History',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to delete Search History.`
  String get Delete_Search_History_Confirm_Message {
    return Intl.message(
      'Are you sure you want to delete Search History.',
      name: 'Delete_Search_History_Confirm_Message',
      desc: '',
      args: [],
    );
  }

  /// `Search History Deleted`
  String get Search_History_Deleted {
    return Intl.message(
      'Search History Deleted',
      name: 'Search_History_Deleted',
      desc: '',
      args: [],
    );
  }

  /// `Backup and Restore`
  String get Backup_And_Restore {
    return Intl.message(
      'Backup and Restore',
      name: 'Backup_And_Restore',
      desc: '',
      args: [],
    );
  }

  /// `Backup`
  String get Backup {
    return Intl.message('Backup', name: 'Backup', desc: '', args: []);
  }

  /// `Restore`
  String get Restore {
    return Intl.message('Restore', name: 'Restore', desc: '', args: []);
  }

  /// `Share`
  String get Share {
    return Intl.message('Share', name: 'Share', desc: '', args: []);
  }

  /// `Save`
  String get Save {
    return Intl.message('Save', name: 'Save', desc: '', args: []);
  }

  /// `Backed up successfully at`
  String get Backup_Success {
    return Intl.message(
      'Backed up successfully at',
      name: 'Backup_Success',
      desc: '',
      args: [],
    );
  }

  /// `Failed to back up Data`
  String get Backup_Failed {
    return Intl.message(
      'Failed to back up Data',
      name: 'Backup_Failed',
      desc: '',
      args: [],
    );
  }

  /// `Data successfully restored`
  String get Restore_Success {
    return Intl.message(
      'Data successfully restored',
      name: 'Restore_Success',
      desc: '',
      args: [],
    );
  }

  /// `Failed to restore Data`
  String get Restore_Failed {
    return Intl.message(
      'Failed to restore Data',
      name: 'Restore_Failed',
      desc: '',
      args: [],
    );
  }

  /// `Select Backup`
  String get Select_Backup {
    return Intl.message(
      'Select Backup',
      name: 'Select_Backup',
      desc: '',
      args: [],
    );
  }

  /// `About`
  String get About {
    return Intl.message('About', name: 'About', desc: '', args: []);
  }

  /// `Name`
  String get Name {
    return Intl.message('Name', name: 'Name', desc: '', args: []);
  }

  /// `Version`
  String get Version {
    return Intl.message('Version', name: 'Version', desc: '', args: []);
  }

  /// `Developer`
  String get Developer {
    return Intl.message('Developer', name: 'Developer', desc: '', args: []);
  }

  /// `Sheikh Haziq`
  String get Sheikh_Haziq {
    return Intl.message(
      'Sheikh Haziq',
      name: 'Sheikh_Haziq',
      desc: '',
      args: [],
    );
  }

  /// `Organisation`
  String get Organisation {
    return Intl.message(
      'Organisation',
      name: 'Organisation',
      desc: '',
      args: [],
    );
  }

  /// `Jhelum Corp`
  String get Jhelum_Corp {
    return Intl.message('Jhelum Corp', name: 'Jhelum_Corp', desc: '', args: []);
  }

  /// `Telegram`
  String get Telegram {
    return Intl.message('Telegram', name: 'Telegram', desc: '', args: []);
  }

  /// `Contributors`
  String get Contributors {
    return Intl.message(
      'Contributors',
      name: 'Contributors',
      desc: '',
      args: [],
    );
  }

  /// `Source Code`
  String get Source_Code {
    return Intl.message('Source Code', name: 'Source_Code', desc: '', args: []);
  }

  /// `Bug Report`
  String get Bug_Report {
    return Intl.message('Bug Report', name: 'Bug_Report', desc: '', args: []);
  }

  /// `Feature Request`
  String get Feature_Request {
    return Intl.message(
      'Feature Request',
      name: 'Feature_Request',
      desc: '',
      args: [],
    );
  }

  /// `Made in Kashmir`
  String get Made_In_Kashmir {
    return Intl.message(
      'Made in Kashmir',
      name: 'Made_In_Kashmir',
      desc: '',
      args: [],
    );
  }

  /// `Check for Update`
  String get Check_For_Update {
    return Intl.message(
      'Check for Update',
      name: 'Check_For_Update',
      desc: '',
      args: [],
    );
  }

  /// `Progress`
  String get Progress {
    return Intl.message('Progress', name: 'Progress', desc: '', args: []);
  }

  /// `Play Next`
  String get Play_Next {
    return Intl.message('Play Next', name: 'Play_Next', desc: '', args: []);
  }

  /// `Add To Queue`
  String get Add_To_Queue {
    return Intl.message(
      'Add To Queue',
      name: 'Add_To_Queue',
      desc: '',
      args: [],
    );
  }

  /// `Add To Favourites`
  String get Add_To_Favourites {
    return Intl.message(
      'Add To Favourites',
      name: 'Add_To_Favourites',
      desc: '',
      args: [],
    );
  }

  /// `Remove From Favourites`
  String get Remove_From_Favourites {
    return Intl.message(
      'Remove From Favourites',
      name: 'Remove_From_Favourites',
      desc: '',
      args: [],
    );
  }

  /// `Download`
  String get Download {
    return Intl.message('Download', name: 'Download', desc: '', args: []);
  }

  /// `Add To Playlist`
  String get Add_To_Playlist {
    return Intl.message(
      'Add To Playlist',
      name: 'Add_To_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Start Radio`
  String get Start_Radio {
    return Intl.message('Start Radio', name: 'Start_Radio', desc: '', args: []);
  }

  /// `Album`
  String get Album {
    return Intl.message('Album', name: 'Album', desc: '', args: []);
  }

  /// `Rename`
  String get Rename {
    return Intl.message('Rename', name: 'Rename', desc: '', args: []);
  }

  /// `Add To Library`
  String get Add_To_Library {
    return Intl.message(
      'Add To Library',
      name: 'Add_To_Library',
      desc: '',
      args: [],
    );
  }

  /// `Remove From Library`
  String get Remove_From_Library {
    return Intl.message(
      'Remove From Library',
      name: 'Remove_From_Library',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to delete this item?`
  String get Delete_Item_Message {
    return Intl.message(
      'Are you sure you want to delete this item?',
      name: 'Delete_Item_Message',
      desc: '',
      args: [],
    );
  }

  /// `Equalizer`
  String get Equalizer {
    return Intl.message('Equalizer', name: 'Equalizer', desc: '', args: []);
  }

  /// `Sleep Timer`
  String get Sleep_Timer {
    return Intl.message('Sleep Timer', name: 'Sleep_Timer', desc: '', args: []);
  }

  /// `Create Playlist`
  String get Create_Playlist {
    return Intl.message(
      'Create Playlist',
      name: 'Create_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Playlist Name`
  String get Playlist_Name {
    return Intl.message(
      'Playlist Name',
      name: 'Playlist_Name',
      desc: '',
      args: [],
    );
  }

  /// `Create`
  String get Create {
    return Intl.message('Create', name: 'Create', desc: '', args: []);
  }

  /// `Import Playlist`
  String get Import_Playlist {
    return Intl.message(
      'Import Playlist',
      name: 'Import_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Import`
  String get Import {
    return Intl.message('Import', name: 'Import', desc: '', args: []);
  }

  /// `Rename Playlist`
  String get Rename_Playlist {
    return Intl.message(
      'Rename Playlist',
      name: 'Rename_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Done`
  String get Done {
    return Intl.message('Done', name: 'Done', desc: '', args: []);
  }

  /// `Cancel`
  String get Cancel {
    return Intl.message('Cancel', name: 'Cancel', desc: '', args: []);
  }

  /// `Confirm`
  String get Confirm {
    return Intl.message('Confirm', name: 'Confirm', desc: '', args: []);
  }

  /// `Yes`
  String get Yes {
    return Intl.message('Yes', name: 'Yes', desc: '', args: []);
  }

  /// `No`
  String get No {
    return Intl.message('No', name: 'No', desc: '', args: []);
  }

  /// `Show More`
  String get Show_More {
    return Intl.message('Show More', name: 'Show_More', desc: '', args: []);
  }

  /// `Show Less`
  String get Show_Less {
    return Intl.message('Show Less', name: 'Show_Less', desc: '', args: []);
  }

  /// `Remove`
  String get Remove {
    return Intl.message('Remove', name: 'Remove', desc: '', args: []);
  }

  /// `High`
  String get High {
    return Intl.message('High', name: 'High', desc: '', args: []);
  }

  /// `Low`
  String get Low {
    return Intl.message('Low', name: 'Low', desc: '', args: []);
  }

  /// `Songs will start playing soon.`
  String get Songs_Will_Start_Playing_Soon {
    return Intl.message(
      'Songs will start playing soon.',
      name: 'Songs_Will_Start_Playing_Soon',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to remove it?`
  String get Remove_Message {
    return Intl.message(
      'Are you sure you want to remove it?',
      name: 'Remove_Message',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to remove it from YTMusic?`
  String get Remove_From_YTMusic_Message {
    return Intl.message(
      'Are you sure you want to remove it from YTMusic?',
      name: 'Remove_From_YTMusic_Message',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to clear all history?`
  String get Remove_All_History_Message {
    return Intl.message(
      'Are you sure you want to clear all history?',
      name: 'Remove_All_History_Message',
      desc: '',
      args: [],
    );
  }

  /// `Copied to Clipboard`
  String get Copied_To_Clipboard {
    return Intl.message(
      'Copied to Clipboard',
      name: 'Copied_To_Clipboard',
      desc: '',
      args: [],
    );
  }

  /// `No Internet Connection`
  String get No_Internet_Connection {
    return Intl.message(
      'No Internet Connection',
      name: 'No_Internet_Connection',
      desc: '',
      args: [],
    );
  }

  /// `Go to Downloads`
  String get Go_To_Downloads {
    return Intl.message(
      'Go to Downloads',
      name: 'Go_To_Downloads',
      desc: '',
      args: [],
    );
  }

  /// `Retry`
  String get Retry {
    return Intl.message('Retry', name: 'Retry', desc: '', args: []);
  }

  /// `Playlist not available`
  String get Playlist_Not_Available {
    return Intl.message(
      'Playlist not available',
      name: 'Playlist_Not_Available',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to delete them?`
  String get Confirm_Delete_All_Message {
    return Intl.message(
      'Are you sure you want to delete them?',
      name: 'Confirm_Delete_All_Message',
      desc: '',
      args: [],
    );
  }

  /// `Downloading`
  String get Downloading {
    return Intl.message('Downloading', name: 'Downloading', desc: '', args: []);
  }

  /// `Restore Missing Songs`
  String get Restore_Missing_Songs {
    return Intl.message(
      'Restore Missing Songs',
      name: 'Restore_Missing_Songs',
      desc: '',
      args: [],
    );
  }

  /// `Delete All Songs`
  String get Delete_All_Songs {
    return Intl.message(
      'Delete All Songs',
      name: 'Delete_All_Songs',
      desc: '',
      args: [],
    );
  }

  /// `Download started...`
  String get Download_Started {
    return Intl.message(
      'Download started...',
      name: 'Download_Started',
      desc: '',
      args: [],
    );
  }

  /// `Restoring Missing Songs...`
  String get Restoring_Missing_Songs {
    return Intl.message(
      'Restoring Missing Songs...',
      name: 'Restoring_Missing_Songs',
      desc: '',
      args: [],
    );
  }

  /// `Deleting Songs...`
  String get Deleting_Songs {
    return Intl.message(
      'Deleting Songs...',
      name: 'Deleting_Songs',
      desc: '',
      args: [],
    );
  }

  /// `In Progress`
  String get In_Progress {
    return Intl.message('In Progress', name: 'In_Progress', desc: '', args: []);
  }

  /// `Queued`
  String get Queued {
    return Intl.message('Queued', name: 'Queued', desc: '', args: []);
  }

  /// `Queued ({count})`
  String Queued_Count(Object count) {
    return Intl.message(
      'Queued ($count)',
      name: 'Queued_Count',
      desc: '',
      args: [count],
    );
  }

  /// `File not found`
  String get File_Not_Found {
    return Intl.message(
      'File not found',
      name: 'File_Not_Found',
      desc: '',
      args: [],
    );
  }

  /// `Play All`
  String get Play_All {
    return Intl.message('Play All', name: 'Play_All', desc: '', args: []);
  }

  /// `Rotate your device to type.`
  String get Rotate_Device {
    return Intl.message(
      'Rotate your device to type.',
      name: 'Rotate_Device',
      desc: '',
      args: [],
    );
  }

  /// `Play a song to see the equalizer.`
  String get View_Equalizer {
    return Intl.message(
      'Play a song to see the equalizer.',
      name: 'View_Equalizer',
      desc: '',
      args: [],
    );
  }

  /// `No offline songs available`
  String get No_Offline_Songs {
    return Intl.message(
      'No offline songs available',
      name: 'No_Offline_Songs',
      desc: '',
      args: [],
    );
  }

  /// `Edit`
  String get Edit {
    return Intl.message('Edit', name: 'Edit', desc: '', args: []);
  }

  /// `Edit Playlist`
  String get Edit_Playlist {
    return Intl.message(
      'Edit Playlist',
      name: 'Edit_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Select Playlist Icon`
  String get Select_Playlist_Icon {
    return Intl.message(
      'Select Playlist Icon',
      name: 'Select_Playlist_Icon',
      desc: '',
      args: [],
    );
  }

  /// `Top Results`
  String get Top_Results {
    return Intl.message('Top Results', name: 'Top_Results', desc: '', args: []);
  }

  /// `Other Results`
  String get Other_Results {
    return Intl.message(
      'Other Results',
      name: 'Other_Results',
      desc: '',
      args: [],
    );
  }

  /// `Library health`
  String get Library_Health {
    return Intl.message(
      'Library health',
      name: 'Library_Health',
      desc: '',
      args: [],
    );
  }

  /// `Recent searches`
  String get Recent_Searches {
    return Intl.message(
      'Recent searches',
      name: 'Recent_Searches',
      desc: '',
      args: [],
    );
  }

  /// `Clear recent searches`
  String get Clear_Recent_Searches {
    return Intl.message(
      'Clear recent searches',
      name: 'Clear_Recent_Searches',
      desc: '',
      args: [],
    );
  }

  /// `Play from downloads first`
  String get Play_Downloads_First {
    return Intl.message(
      'Play from downloads first',
      name: 'Play_Downloads_First',
      desc: '',
      args: [],
    );
  }

  /// `Use a downloaded copy when available. Saves mobile data.`
  String get Play_Downloads_First_Desc {
    return Intl.message(
      'Use a downloaded copy when available. Saves mobile data.',
      name: 'Play_Downloads_First_Desc',
      desc: '',
      args: [],
    );
  }

  /// `Mini player`
  String get Mini_Player {
    return Intl.message('Mini player', name: 'Mini_Player', desc: '', args: []);
  }

  /// `Exit mini player`
  String get Exit_Mini_Player {
    return Intl.message(
      'Exit mini player',
      name: 'Exit_Mini_Player',
      desc: '',
      args: [],
    );
  }

  /// `Filter by source`
  String get Filter_By_Source {
    return Intl.message(
      'Filter by source',
      name: 'Filter_By_Source',
      desc: '',
      args: [],
    );
  }

  /// `Filter by result type`
  String get Filter_By_Type {
    return Intl.message(
      'Filter by result type',
      name: 'Filter_By_Type',
      desc: '',
      args: [],
    );
  }

  /// `Filter by length`
  String get Filter_By_Length {
    return Intl.message(
      'Filter by length',
      name: 'Filter_By_Length',
      desc: '',
      args: [],
    );
  }

  /// `All sources`
  String get All_Sources {
    return Intl.message('All sources', name: 'All_Sources', desc: '', args: []);
  }

  /// `Local files`
  String get Local_Files {
    return Intl.message('Local files', name: 'Local_Files', desc: '', args: []);
  }

  /// `All types`
  String get All_Types {
    return Intl.message('All types', name: 'All_Types', desc: '', args: []);
  }

  /// `Videos`
  String get Videos {
    return Intl.message('Videos', name: 'Videos', desc: '', args: []);
  }

  /// `Any length`
  String get Any_Length {
    return Intl.message('Any length', name: 'Any_Length', desc: '', args: []);
  }

  /// `Under 3 min`
  String get Under_3_Minutes {
    return Intl.message(
      'Under 3 min',
      name: 'Under_3_Minutes',
      desc: '',
      args: [],
    );
  }

  /// `3-10 min`
  String get From_3_To_10_Minutes {
    return Intl.message(
      '3-10 min',
      name: 'From_3_To_10_Minutes',
      desc: '',
      args: [],
    );
  }

  /// `Over 10 min`
  String get Over_10_Minutes {
    return Intl.message(
      'Over 10 min',
      name: 'Over_10_Minutes',
      desc: '',
      args: [],
    );
  }

  /// `Rescan local folder`
  String get Rescan_Local_Folder {
    return Intl.message(
      'Rescan local folder',
      name: 'Rescan_Local_Folder',
      desc: '',
      args: [],
    );
  }

  /// `Remove broken downloads`
  String get Remove_Broken_Downloads {
    return Intl.message(
      'Remove broken downloads',
      name: 'Remove_Broken_Downloads',
      desc: '',
      args: [],
    );
  }

  /// `Remove missing`
  String get Remove_Missing {
    return Intl.message(
      'Remove missing',
      name: 'Remove_Missing',
      desc: '',
      args: [],
    );
  }

  /// `Remove copy`
  String get Remove_Copy {
    return Intl.message('Remove copy', name: 'Remove_Copy', desc: '', args: []);
  }

  /// `Check again`
  String get Check_Again {
    return Intl.message('Check again', name: 'Check_Again', desc: '', args: []);
  }

  /// `Back`
  String get Back {
    return Intl.message('Back', name: 'Back', desc: '', args: []);
  }

  /// `Streaming`
  String get Streaming {
    return Intl.message('Streaming', name: 'Streaming', desc: '', args: []);
  }

  /// `Remote servers`
  String get Remote_Servers {
    return Intl.message(
      'Remote servers',
      name: 'Remote_Servers',
      desc: '',
      args: [],
    );
  }

  /// `On`
  String get On {
    return Intl.message('On', name: 'On', desc: '', args: []);
  }

  /// `Off`
  String get Off {
    return Intl.message('Off', name: 'Off', desc: '', args: []);
  }

  /// `Downloaded`
  String get Downloaded {
    return Intl.message('Downloaded', name: 'Downloaded', desc: '', args: []);
  }

  /// `Clear search`
  String get Clear_Search {
    return Intl.message(
      'Clear search',
      name: 'Clear_Search',
      desc: '',
      args: [],
    );
  }

  /// `Search local files, downloads, streaming and remote servers.`
  String get Search_Empty_Hint {
    return Intl.message(
      'Search local files, downloads, streaming and remote servers.',
      name: 'Search_Empty_Hint',
      desc: '',
      args: [],
    );
  }

  /// `Turn on a source to search.`
  String get Turn_On_Source {
    return Intl.message(
      'Turn on a source to search.',
      name: 'Turn_On_Source',
      desc: '',
      args: [],
    );
  }

  /// `Turn on {source} to search.`
  String Turn_On_Source_Name(Object source) {
    return Intl.message(
      'Turn on $source to search.',
      name: 'Turn_On_Source_Name',
      desc: '',
      args: [source],
    );
  }

  /// `Play all`
  String get Play_All_Results {
    return Intl.message(
      'Play all',
      name: 'Play_All_Results',
      desc: '',
      args: [],
    );
  }

  /// `Skipped while offline.`
  String get Skipped_While_Offline {
    return Intl.message(
      'Skipped while offline.',
      name: 'Skipped_While_Offline',
      desc: '',
      args: [],
    );
  }

  /// `No matches in {source}.`
  String No_Matches_In(Object source) {
    return Intl.message(
      'No matches in $source.',
      name: 'No_Matches_In',
      desc: '',
      args: [source],
    );
  }

  /// `No matches with these filters in {source}.`
  String No_Matches_With_Filters(Object source) {
    return Intl.message(
      'No matches with these filters in $source.',
      name: 'No_Matches_With_Filters',
      desc: '',
      args: [source],
    );
  }

  /// `Resume download`
  String get Resume_Download {
    return Intl.message(
      'Resume download',
      name: 'Resume_Download',
      desc: '',
      args: [],
    );
  }

  /// `Download failed. Tap to try again`
  String get Download_Failed_Try_Again {
    return Intl.message(
      'Download failed. Tap to try again',
      name: 'Download_Failed_Try_Again',
      desc: '',
      args: [],
    );
  }

  /// `More options`
  String get More_Options {
    return Intl.message(
      'More options',
      name: 'More_Options',
      desc: '',
      args: [],
    );
  }

  /// `Could not check the library.`
  String get Could_Not_Check_Library {
    return Intl.message(
      'Could not check the library.',
      name: 'Could_Not_Check_Library',
      desc: '',
      args: [],
    );
  }

  /// `Could not finish this repair.`
  String get Could_Not_Finish_Repair {
    return Intl.message(
      'Could not finish this repair.',
      name: 'Could_Not_Finish_Repair',
      desc: '',
      args: [],
    );
  }

  /// `Choose a local music folder first.`
  String get Choose_Local_Folder_First {
    return Intl.message(
      'Choose a local music folder first.',
      name: 'Choose_Local_Folder_First',
      desc: '',
      args: [],
    );
  }

  /// `Local folder refreshed. {count} songs.`
  String Local_Folder_Refreshed(Object count) {
    return Intl.message(
      'Local folder refreshed. $count songs.',
      name: 'Local_Folder_Refreshed',
      desc: '',
      args: [count],
    );
  }

  /// `Retrying 1 failed download.`
  String get Retrying_One_Failed_Download {
    return Intl.message(
      'Retrying 1 failed download.',
      name: 'Retrying_One_Failed_Download',
      desc: '',
      args: [],
    );
  }

  /// `Retrying {count} failed downloads.`
  String Retrying_Failed_Downloads(Object count) {
    return Intl.message(
      'Retrying $count failed downloads.',
      name: 'Retrying_Failed_Downloads',
      desc: '',
      args: [count],
    );
  }

  /// `Remove 1 broken download?`
  String get Remove_Broken_Download_Confirm {
    return Intl.message(
      'Remove 1 broken download?',
      name: 'Remove_Broken_Download_Confirm',
      desc: '',
      args: [],
    );
  }

  /// `Remove {count} broken downloads?`
  String Remove_Broken_Downloads_Confirm(Object count) {
    return Intl.message(
      'Remove $count broken downloads?',
      name: 'Remove_Broken_Downloads_Confirm',
      desc: '',
      args: [count],
    );
  }

  /// `1 broken download removed.`
  String get Removed_One_Broken_Download {
    return Intl.message(
      '1 broken download removed.',
      name: 'Removed_One_Broken_Download',
      desc: '',
      args: [],
    );
  }

  /// `{count} broken downloads removed.`
  String Removed_Broken_Downloads(Object count) {
    return Intl.message(
      '$count broken downloads removed.',
      name: 'Removed_Broken_Downloads',
      desc: '',
      args: [count],
    );
  }

  /// `Remove 1 missing song from "{playlist}"?`
  String Remove_Missing_One_From_Playlist(Object playlist) {
    return Intl.message(
      'Remove 1 missing song from "$playlist"?',
      name: 'Remove_Missing_One_From_Playlist',
      desc: '',
      args: [playlist],
    );
  }

  /// `Remove {count} missing songs from "{playlist}"?`
  String Remove_Missing_From_Playlist(Object count, Object playlist) {
    return Intl.message(
      'Remove $count missing songs from "$playlist"?',
      name: 'Remove_Missing_From_Playlist',
      desc: '',
      args: [count, playlist],
    );
  }

  /// `Missing songs removed from playlist.`
  String get Missing_Songs_Removed_From_Playlist {
    return Intl.message(
      'Missing songs removed from playlist.',
      name: 'Missing_Songs_Removed_From_Playlist',
      desc: '',
      args: [],
    );
  }

  /// `Remove 1 duplicate download?`
  String get Remove_Duplicate_Download_Confirm {
    return Intl.message(
      'Remove 1 duplicate download?',
      name: 'Remove_Duplicate_Download_Confirm',
      desc: '',
      args: [],
    );
  }

  /// `Remove {count} duplicate downloads?`
  String Remove_Duplicate_Downloads_Confirm(Object count) {
    return Intl.message(
      'Remove $count duplicate downloads?',
      name: 'Remove_Duplicate_Downloads_Confirm',
      desc: '',
      args: [count],
    );
  }

  /// `1 duplicate download removed.`
  String get Removed_One_Duplicate_Download {
    return Intl.message(
      '1 duplicate download removed.',
      name: 'Removed_One_Duplicate_Download',
      desc: '',
      args: [],
    );
  }

  /// `{count} duplicate downloads removed.`
  String Removed_Duplicate_Downloads(Object count) {
    return Intl.message(
      '$count duplicate downloads removed.',
      name: 'Removed_Duplicate_Downloads',
      desc: '',
      args: [count],
    );
  }

  /// `Your library looks healthy.`
  String get Library_Healthy_Title {
    return Intl.message(
      'Your library looks healthy.',
      name: 'Library_Healthy_Title',
      desc: '',
      args: [],
    );
  }

  /// `No missing files, broken downloads or duplicate songs were found.`
  String get Library_Healthy_Desc {
    return Intl.message(
      'No missing files, broken downloads or duplicate songs were found.',
      name: 'Library_Healthy_Desc',
      desc: '',
      args: [],
    );
  }

  /// `Missing local files ({count})`
  String Missing_Local_Files_Section(Object count) {
    return Intl.message(
      'Missing local files ($count)',
      name: 'Missing_Local_Files_Section',
      desc: '',
      args: [count],
    );
  }

  /// `Update the local song list.`
  String get Update_Local_Song_List {
    return Intl.message(
      'Update the local song list.',
      name: 'Update_Local_Song_List',
      desc: '',
      args: [],
    );
  }

  /// `No file path.`
  String get No_File_Path {
    return Intl.message(
      'No file path.',
      name: 'No_File_Path',
      desc: '',
      args: [],
    );
  }

  /// `Broken downloads ({count})`
  String Broken_Downloads_Section(Object count) {
    return Intl.message(
      'Broken downloads ($count)',
      name: 'Broken_Downloads_Section',
      desc: '',
      args: [count],
    );
  }

  /// `Retry 1 failed download`
  String get Retry_One_Failed_Download {
    return Intl.message(
      'Retry 1 failed download',
      name: 'Retry_One_Failed_Download',
      desc: '',
      args: [],
    );
  }

  /// `Retry {count} failed downloads`
  String Retry_Failed_Downloads(Object count) {
    return Intl.message(
      'Retry $count failed downloads',
      name: 'Retry_Failed_Downloads',
      desc: '',
      args: [count],
    );
  }

  /// `Delete these entries from Downloads.`
  String get Delete_Broken_Entries_Subtitle {
    return Intl.message(
      'Delete these entries from Downloads.',
      name: 'Delete_Broken_Entries_Subtitle',
      desc: '',
      args: [],
    );
  }

  /// `Playlists with missing songs ({count})`
  String Playlists_Missing_Songs_Section(Object count) {
    return Intl.message(
      'Playlists with missing songs ($count)',
      name: 'Playlists_Missing_Songs_Section',
      desc: '',
      args: [count],
    );
  }

  /// `Duplicate songs ({count})`
  String Duplicate_Songs_Section(Object count) {
    return Intl.message(
      'Duplicate songs ($count)',
      name: 'Duplicate_Songs_Section',
      desc: '',
      args: [count],
    );
  }

  /// `1 issue found.`
  String get Issues_Found_One {
    return Intl.message(
      '1 issue found.',
      name: 'Issues_Found_One',
      desc: '',
      args: [],
    );
  }

  /// `{count} issues found.`
  String Issues_Found(Object count) {
    return Intl.message(
      '$count issues found.',
      name: 'Issues_Found',
      desc: '',
      args: [count],
    );
  }

  /// `Download failed.`
  String get Health_Reason_Download_Failed {
    return Intl.message(
      'Download failed.',
      name: 'Health_Reason_Download_Failed',
      desc: '',
      args: [],
    );
  }

  /// `File is missing.`
  String get Health_Reason_File_Missing {
    return Intl.message(
      'File is missing.',
      name: 'Health_Reason_File_Missing',
      desc: '',
      args: [],
    );
  }

  /// `Local file is missing.`
  String get Health_Reason_Local_File_Missing {
    return Intl.message(
      'Local file is missing.',
      name: 'Health_Reason_Local_File_Missing',
      desc: '',
      args: [],
    );
  }

  /// `Downloaded file is missing.`
  String get Health_Reason_Downloaded_File_Missing {
    return Intl.message(
      'Downloaded file is missing.',
      name: 'Health_Reason_Downloaded_File_Missing',
      desc: '',
      args: [],
    );
  }

  /// `Unknown title`
  String get Unknown_Title {
    return Intl.message(
      'Unknown title',
      name: 'Unknown_Title',
      desc: '',
      args: [],
    );
  }

  /// `Playlist`
  String get Playlist_Fallback {
    return Intl.message(
      'Playlist',
      name: 'Playlist_Fallback',
      desc: '',
      args: [],
    );
  }

  /// `Player`
  String get Player_Title {
    return Intl.message('Player', name: 'Player_Title', desc: '', args: []);
  }

  /// `Gapless playback`
  String get Gapless_Playback {
    return Intl.message(
      'Gapless playback',
      name: 'Gapless_Playback',
      desc: '',
      args: [],
    );
  }

  /// `No gap between songs. Applies after restart.`
  String get Gapless_Playback_Desc {
    return Intl.message(
      'No gap between songs. Applies after restart.',
      name: 'Gapless_Playback_Desc',
      desc: '',
      args: [],
    );
  }

  /// `Crossfade`
  String get Crossfade {
    return Intl.message('Crossfade', name: 'Crossfade', desc: '', args: []);
  }

  /// `Fade out the end of a song and fade in the next one`
  String get Crossfade_Desc {
    return Intl.message(
      'Fade out the end of a song and fade in the next one',
      name: 'Crossfade_Desc',
      desc: '',
      args: [],
    );
  }

  /// `{count} seconds`
  String Seconds_Count(Object count) {
    return Intl.message(
      '$count seconds',
      name: 'Seconds_Count',
      desc: '',
      args: [count],
    );
  }

  /// `Saved queues`
  String get Saved_Queues {
    return Intl.message(
      'Saved queues',
      name: 'Saved_Queues',
      desc: '',
      args: [],
    );
  }

  /// `Continue or delete saved playback queues`
  String get Saved_Queues_Desc {
    return Intl.message(
      'Continue or delete saved playback queues',
      name: 'Saved_Queues_Desc',
      desc: '',
      args: [],
    );
  }

  /// `Continue playback?`
  String get Continue_Playback {
    return Intl.message(
      'Continue playback?',
      name: 'Continue_Playback',
      desc: '',
      args: [],
    );
  }

  /// `1 track`
  String get Track_Count_One {
    return Intl.message('1 track', name: 'Track_Count_One', desc: '', args: []);
  }

  /// `{count} tracks`
  String Track_Count(Object count) {
    return Intl.message(
      '$count tracks',
      name: 'Track_Count',
      desc: '',
      args: [count],
    );
  }

  /// `Delete saved queue`
  String get Delete_Saved_Queue {
    return Intl.message(
      'Delete saved queue',
      name: 'Delete_Saved_Queue',
      desc: '',
      args: [],
    );
  }

  /// `Not now`
  String get Not_Now {
    return Intl.message('Not now', name: 'Not_Now', desc: '', args: []);
  }

  /// `Close`
  String get Close {
    return Intl.message('Close', name: 'Close', desc: '', args: []);
  }

  /// `Pause`
  String get Pause {
    return Intl.message('Pause', name: 'Pause', desc: '', args: []);
  }

  /// `Play`
  String get Play {
    return Intl.message('Play', name: 'Play', desc: '', args: []);
  }

  /// `Next`
  String get Next {
    return Intl.message('Next', name: 'Next', desc: '', args: []);
  }

  /// `Previous`
  String get Previous {
    return Intl.message('Previous', name: 'Previous', desc: '', args: []);
  }

  /// `Now playing`
  String get Now_Playing {
    return Intl.message('Now playing', name: 'Now_Playing', desc: '', args: []);
  }

  /// `Remove this missing local song from the cache?`
  String get Remove_Missing_Local_Confirm {
    return Intl.message(
      'Remove this missing local song from the cache?',
      name: 'Remove_Missing_Local_Confirm',
      desc: '',
      args: [],
    );
  }

  /// `Missing local song removed.`
  String get Missing_Local_Removed {
    return Intl.message(
      'Missing local song removed.',
      name: 'Missing_Local_Removed',
      desc: '',
      args: [],
    );
  }

  /// `Restore this backup?`
  String get Restore_Confirm_Title {
    return Intl.message(
      'Restore this backup?',
      name: 'Restore_Confirm_Title',
      desc: '',
      args: [],
    );
  }

  /// `This backup contains:`
  String get Backup_Contains {
    return Intl.message(
      'This backup contains:',
      name: 'Backup_Contains',
      desc: '',
      args: [],
    );
  }

  /// `Find downloaded files?`
  String get Find_Downloaded_Files {
    return Intl.message(
      'Find downloaded files?',
      name: 'Find_Downloaded_Files',
      desc: '',
      args: [],
    );
  }

  /// `{count} downloaded tracks are not in their old folder. Choose the folder where the files are now, or skip this step and download them again later.`
  String Missing_Downloaded_Files_Message(Object count) {
    return Intl.message(
      '$count downloaded tracks are not in their old folder. Choose the folder where the files are now, or skip this step and download them again later.',
      name: 'Missing_Downloaded_Files_Message',
      desc: '',
      args: [count],
    );
  }

  /// `Skip`
  String get Skip {
    return Intl.message('Skip', name: 'Skip', desc: '', args: []);
  }

  /// `Choose folder`
  String get Choose_Folder {
    return Intl.message(
      'Choose folder',
      name: 'Choose_Folder',
      desc: '',
      args: [],
    );
  }

  /// `No matching downloaded files were found.`
  String get No_Matching_Downloads {
    return Intl.message(
      'No matching downloaded files were found.',
      name: 'No_Matching_Downloads',
      desc: '',
      args: [],
    );
  }

  /// `Link matching files?`
  String get Link_Matching_Files {
    return Intl.message(
      'Link matching files?',
      name: 'Link_Matching_Files',
      desc: '',
      args: [],
    );
  }

  /// `{count} downloaded tracks were found in that folder.`
  String Found_Downloaded_Files_Message(Object count) {
    return Intl.message(
      '$count downloaded tracks were found in that folder.',
      name: 'Found_Downloaded_Files_Message',
      desc: '',
      args: [count],
    );
  }

  /// `Link files`
  String get Link_Files {
    return Intl.message('Link files', name: 'Link_Files', desc: '', args: []);
  }

  /// `{count} downloaded tracks linked again.`
  String Downloaded_Tracks_Linked_Again(Object count) {
    return Intl.message(
      '$count downloaded tracks linked again.',
      name: 'Downloaded_Tracks_Linked_Again',
      desc: '',
      args: [count],
    );
  }

  /// `Backups include favourites, playlists, history, search settings, lyrics timing and download records. They do not include your Last.fm keys or your app folder path. After a restore, files stay in your current folder. You can find missing downloads again by choosing their new folder.`
  String get Backup_Description {
    return Intl.message(
      'Backups include favourites, playlists, history, search settings, lyrics timing and download records. They do not include your Last.fm keys or your app folder path. After a restore, files stay in your current folder. You can find missing downloads again by choosing their new folder.',
      name: 'Backup_Description',
      desc: '',
      args: [],
    );
  }

  /// `From Gyawun`
  String get Move_From_Gyawun {
    return Intl.message(
      'From Gyawun',
      name: 'Move_From_Gyawun',
      desc: '',
      args: [],
    );
  }

  /// `Migrate from Gyawun`
  String get Migrate_From_Gyawun {
    return Intl.message(
      'Migrate from Gyawun',
      name: 'Migrate_From_Gyawun',
      desc: '',
      args: [],
    );
  }

  /// `Import favourites, playlists, history, settings and downloads from a Gyawun backup`
  String get Migrate_From_Gyawun_Desc {
    return Intl.message(
      'Import favourites, playlists, history, settings and downloads from a Gyawun backup',
      name: 'Migrate_From_Gyawun_Desc',
      desc: '',
      args: [],
    );
  }

  /// `Restore a Music Jester or Gyawun backup`
  String get Restore_Backup_Subtitle {
    return Intl.message(
      'Restore a Music Jester or Gyawun backup',
      name: 'Restore_Backup_Subtitle',
      desc: '',
      args: [],
    );
  }

  /// `Song History`
  String get Song_History {
    return Intl.message(
      'Song History',
      name: 'Song_History',
      desc: '',
      args: [],
    );
  }

  /// `Theme`
  String get Appearance_Theme {
    return Intl.message('Theme', name: 'Appearance_Theme', desc: '', args: []);
  }

  /// `App Theme`
  String get App_Theme {
    return Intl.message('App Theme', name: 'App_Theme', desc: '', args: []);
  }

  /// `Choose App Theme`
  String get Choose_App_Theme {
    return Intl.message(
      'Choose App Theme',
      name: 'Choose_App_Theme',
      desc: '',
      args: [],
    );
  }

  /// `Jester Green`
  String get Theme_Jester_Green {
    return Intl.message(
      'Jester Green',
      name: 'Theme_Jester_Green',
      desc: '',
      args: [],
    );
  }

  /// `Midnight Blue`
  String get Theme_Midnight_Blue {
    return Intl.message(
      'Midnight Blue',
      name: 'Theme_Midnight_Blue',
      desc: '',
      args: [],
    );
  }

  /// `Sunset Orange`
  String get Theme_Sunset_Orange {
    return Intl.message(
      'Sunset Orange',
      name: 'Theme_Sunset_Orange',
      desc: '',
      args: [],
    );
  }

  /// `Royal Violet`
  String get Theme_Royal_Violet {
    return Intl.message(
      'Royal Violet',
      name: 'Theme_Royal_Violet',
      desc: '',
      args: [],
    );
  }

  /// `Rose Pink`
  String get Theme_Rose_Pink {
    return Intl.message(
      'Rose Pink',
      name: 'Theme_Rose_Pink',
      desc: '',
      args: [],
    );
  }

  /// `Accent Color`
  String get Accent_Color {
    return Intl.message(
      'Accent Color',
      name: 'Accent_Color',
      desc: '',
      args: [],
    );
  }

  /// `Select Accent Color`
  String get Select_Accent_Color {
    return Intl.message(
      'Select Accent Color',
      name: 'Select_Accent_Color',
      desc: '',
      args: [],
    );
  }

  /// `Amoled Black`
  String get Amoled_Black {
    return Intl.message(
      'Amoled Black',
      name: 'Amoled_Black',
      desc: '',
      args: [],
    );
  }

  /// `Choose Theme`
  String get Choose_Theme {
    return Intl.message(
      'Choose Theme',
      name: 'Choose_Theme',
      desc: '',
      args: [],
    );
  }

  /// `System Default`
  String get Theme_System_Default {
    return Intl.message(
      'System Default',
      name: 'Theme_System_Default',
      desc: '',
      args: [],
    );
  }

  /// `Light Mode`
  String get Theme_Light_Mode {
    return Intl.message(
      'Light Mode',
      name: 'Theme_Light_Mode',
      desc: '',
      args: [],
    );
  }

  /// `Dark Mode`
  String get Theme_Dark_Mode {
    return Intl.message(
      'Dark Mode',
      name: 'Theme_Dark_Mode',
      desc: '',
      args: [],
    );
  }

  /// `{country} (automatic)`
  String Country_Automatic(Object country) {
    return Intl.message(
      '$country (automatic)',
      name: 'Country_Automatic',
      desc: '',
      args: [country],
    );
  }

  /// `Choose Country`
  String get Choose_Country {
    return Intl.message(
      'Choose Country',
      name: 'Choose_Country',
      desc: '',
      args: [],
    );
  }

  /// `Music from my country first`
  String get Music_From_My_Country_First {
    return Intl.message(
      'Music from my country first',
      name: 'Music_From_My_Country_First',
      desc: '',
      args: [],
    );
  }

  /// `Show music from {country} first on Home`
  String Music_From_Country_First(Object country) {
    return Intl.message(
      'Show music from $country first on Home',
      name: 'Music_From_Country_First',
      desc: '',
      args: [country],
    );
  }

  /// `Show music from your country first on Home`
  String get Music_From_Country_First_Generic {
    return Intl.message(
      'Show music from your country first on Home',
      name: 'Music_From_Country_First_Generic',
      desc: '',
      args: [],
    );
  }

  /// `Detect my country automatically`
  String get Detect_Country_Automatically {
    return Intl.message(
      'Detect my country automatically',
      name: 'Detect_Country_Automatically',
      desc: '',
      args: [],
    );
  }

  /// `Use this device's region for the content country`
  String get Detect_Country_Subtitle {
    return Intl.message(
      'Use this device\'s region for the content country',
      name: 'Detect_Country_Subtitle',
      desc: '',
      args: [],
    );
  }

  /// `Music from {country}`
  String Music_From_Country(Object country) {
    return Intl.message(
      'Music from $country',
      name: 'Music_From_Country',
      desc: '',
      args: [country],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'es'),
      Locale.fromSubtags(languageCode: 'fr'),
      Locale.fromSubtags(languageCode: 'hi'),
      Locale.fromSubtags(languageCode: 'it'),
      Locale.fromSubtags(languageCode: 'tr'),
      Locale.fromSubtags(languageCode: 'ur'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
