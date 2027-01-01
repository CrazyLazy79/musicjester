// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a hi locale. All the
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
  String get localeName => 'hi';

  static String m0(path) => "पहले से डाउनलोड्स में है: ${path}";

  static String m1(path) => "पहले से लोकल फ़ाइलों में है: ${path}";

  static String m2(option) => "कोई भी ${option}";

  static String m3(count) => "खराब डाउनलोड (${count})";

  static String m4(option) => "${option} चुनें";

  static String m5(source) => "${source} लोड नहीं हो सका। अपना कनेक्शन जाँचें।";

  static String m6(option) => "${option} की सूची लोड नहीं हो सकी।";

  static String m7(country) => "${country} (स्वचालित)";

  static String m8(count) =>
      "डाउनलोड शुरू हुआ। पहले से डाउनलोड्स या लोकल फ़ाइलों में है: ${count}";

  static String m9(count) => "${count} डाउनलोड किए गए ट्रैक फिर से लिंक हुए।";

  static String m10(count) => "डुप्लिकेट गाने (${count})";

  static String m11(label) => "${label} से फ़िल्टर करें";

  static String m12(count) =>
      "उस फ़ोल्डर में ${count} डाउनलोड किए गए ट्रैक मिले।";

  static String m13(count) => "${count} समस्याएँ मिलीं।";

  static String m14(count) => "स्थानीय फ़ोल्डर ताज़ा हुआ। ${count} गाने।";

  static String m15(count) =>
      "${Intl.plural(count, zero: '0 मिलान', one: '1 मिलान', other: '${count} मिलान')}";

  static String m16(count) =>
      "${count} डाउनलोड किए गए ट्रैक अपने पुराने फ़ोल्डर में नहीं हैं। फ़ाइलें अब जिस फ़ोल्डर में हैं उसे चुनें, या यह चरण छोड़ें और बाद में उन्हें फिर से डाउनलोड करें।";

  static String m17(count) => "गुम स्थानीय फ़ाइलें (${count})";

  static String m18(country) => "${country} का संगीत";

  static String m19(country) => "होम पर ${country} का संगीत पहले दिखाएँ";

  static String m20(source) => "${source} में कोई मेल नहीं।";

  static String m21(source) =>
      "इन फ़िल्टरों के साथ ${source} में कोई मेल नहीं।";

  static String m22(count) =>
      "कोई नया डाउनलोड नहीं। पहले से डाउनलोड्स या लोकल फ़ाइलों में है: ${count}";

  static String m23(query) => "\"${query}\" से मेल खाता कोई गाना नहीं मिला।";

  static String m24(count) => "गुम गानों वाली प्लेलिस्ट (${count})";

  static String m25(count) => "कतार में (${count})";

  static String m26(count) => "${count} खराब डाउनलोड हटाएँ?";

  static String m27(count) => "${count} डुप्लिकेट डाउनलोड हटाएँ?";

  static String m28(count, playlist) =>
      "\"${playlist}\" से ${count} गुम गाने हटाएँ?";

  static String m29(playlist) => "\"${playlist}\" से 1 गुम गाना हटाएँ?";

  static String m30(count) => "${count} खराब डाउनलोड हटाए गए।";

  static String m31(count) => "${count} डुप्लिकेट डाउनलोड हटाए गए।";

  static String m32(count) => "${count} विफल डाउनलोड फिर शुरू करें";

  static String m33(count) => "${count} विफल डाउनलोड फिर शुरू हो रहे हैं।";

  static String m34(count) => "${count} सेकंड";

  static String m35(count) =>
      "${Intl.plural(count, zero: '0 गाने', one: '1 गाना', other: '${count} गाने')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'कोई गाना नहीं मिला।', one: '1 गाना मिला।', other: '${count} गाने मिले।')}";

  static String m37(count) => "${count} ट्रैक";

  static String m38(source) => "खोज के लिए ${source} चालू करें।";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'कोई गाने नहीं', one: '1 गाना', other: '${count} गाने')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("के बारे में"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("एक्सेंट रंग"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage("क्लाइंट ID जोड़ें"),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "पसंदीदा में जोड़ें",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage(
      "लाइब्रेरी में जोड़ें",
    ),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट में जोड़ें",
    ),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage("कतार में जोड़ें"),
    "Album": MessageLookupByLibrary.simpleMessage("एल्बम"),
    "Albums": MessageLookupByLibrary.simpleMessage("एल्बम"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("सभी स्रोत"),
    "All_Types": MessageLookupByLibrary.simpleMessage("सभी प्रकार"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "यह गाना पहले से डाउनलोड्स में डाउनलोड हो रहा है।",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("AMOLED काला"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("कोई भी देश"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("कोई भी शैली"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("कोई भी भाषा"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("कोई भी अवधि"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage("ऐप फ़ोल्डर"),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "ऐप जानकारी, लाइसेंस और लिंक",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("ऐप थीम"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("थीम"),
    "Appearence": MessageLookupByLibrary.simpleMessage("दिखावट"),
    "Artists": MessageLookupByLibrary.simpleMessage("कलाकार"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "ऑडियो और प्लेबैक",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "ऑडियो इफ़ेक्ट और प्लेबैक",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "समान गाने अपने आप चलाएँ",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("वापस"),
    "Backup": MessageLookupByLibrary.simpleMessage("बैकअप"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "बैकअप और पुनर्स्थापना",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "बैकअप और स्टोरेज",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "इस बैकअप में यह शामिल है:",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "बैकअप में पसंदीदा, प्लेलिस्ट, इतिहास, खोज सेटिंग्स, बोलों का समय मिलान और डाउनलोड रिकॉर्ड शामिल हैं। इनमें आपकी Last.fm कुंजियाँ या आपके ऐप फ़ोल्डर का पथ शामिल नहीं है। पुनर्स्थापना के बाद, फ़ाइलें आपके वर्तमान फ़ोल्डर में रहती हैं। आप छूटे हुए डाउनलोड उनका नया फ़ोल्डर चुनकर फिर से ढूँढ सकते हैं।",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "डेटा का बैकअप नहीं बन सका",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "बैकअप, रिस्टोर और माइग्रेट",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "बैकअप सफलतापूर्वक बनाया गया:",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "ग्यावुन को ठीक से काम करने के लिए बैटरी ऑप्टिमाइजेशन को अक्षम करने के लिए यहां क्लिक करें",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "बैटरी ऑप्टिमाइजेशन पता चला",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("बग रिपोर्ट"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage(
      "मुझे एक कॉफी खरीदें",
    ),
    "Cancel": MessageLookupByLibrary.simpleMessage("रद्द करें"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "दोहराव मोड बदलें",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("फिर से जाँचें"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "अपडेट के लिए जाँचें",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage("ऐप थीम चुनें"),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("देश चुनें"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड गुणवत्ता चुनें",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("फ़ोल्डर चुनें"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("शैली चुनें"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage("भाषा चुनें"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "पहले स्थानीय संगीत फ़ोल्डर चुनें।",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "स्ट्रीमिंग गुणवत्ता चुनें",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("थीम चुनें"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("फ़ोल्डर हटाएँ"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "हाल की खोजें साफ़ करें",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("खोज साफ़ करें"),
    "Client_Id": MessageLookupByLibrary.simpleMessage("क्लाइंट ID"),
    "Close": MessageLookupByLibrary.simpleMessage("बंद करें"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("प्लेयर बंद करें"),
    "Confirm": MessageLookupByLibrary.simpleMessage("पुष्टि करें"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "क्या आप इन्हें हटाना चाहते हैं?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("सामग्री"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "कंटेंट क्षेत्र, भाषा और ऑडियो गुणवत्ता",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक जारी रखें?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("योगदानकर्ता"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "क्लिपबोर्ड पर कॉपी किया गया",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "लाइब्रेरी की जाँच नहीं हो सकी।",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "यह मरम्मत पूरी नहीं हो सकी।",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "यह शैली लोड नहीं हो सकी। अपना कनेक्शन जाँचें और फिर कोशिश करें।",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "और आइटम लोड नहीं हो सके।",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "यह पृष्ठ लोड नहीं हो सका। अपना कनेक्शन जाँचें और फिर कोशिश करें।",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "रेडियो स्टेशन लोड नहीं हो सके। अपना कनेक्शन जाँचें।",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "यह गाना लोड नहीं हो सका।",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "VLC नहीं खुल सका।",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "यह ट्रैक चल नहीं सका।",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "यह फ़ोल्डर स्कैन नहीं हो सका।",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "यह सेटिंग अपडेट नहीं हो सकी।",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("देश"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("बनाएं"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage("प्लेलिस्ट बनाएं"),
    "Crossfade": MessageLookupByLibrary.simpleMessage("क्रॉसफ़ेड"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "एक गाने का अंत धीमा करें और अगले की शुरुआत धीरे बढ़ाएँ",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड गुणवत्ता",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage("सभी गाने हटाएँ"),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "इन प्रविष्टियों को डाउनलोड से हटाएँ।",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "क्या आप वाकई इस आइटम को हटाना चाहते हैं?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक इतिहास हटाएं",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "क्या आप वाकई प्लेबैक इतिहास हटाना चाहते हैं।",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "सहेजी गई कतार हटाएँ",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "खोज इतिहास हटाएं",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "क्या आप वाकई खोज इतिहास हटाना चाहते हैं।",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage(
      "गाने हटाए जा रहे हैं...",
    ),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "मेरा देश अपने आप पहचानें",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "सामग्री देश के लिए इस डिवाइस का क्षेत्र उपयोग करें",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("डेवलपर"),
    "Donate": MessageLookupByLibrary.simpleMessage("दान करें"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "ग्यावुन के विकास का समर्थन करें",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("हो गया"),
    "Download": MessageLookupByLibrary.simpleMessage("डाउनलोड"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड विफल। फिर कोशिश करने के लिए टैप करें",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage("गाना डाउनलोड करें"),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड शुरू हुआ...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("डाउनलोड किया गया"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("डाउनलोड हो रहा है"),
    "Downloads": MessageLookupByLibrary.simpleMessage("डाउनलोड"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage("डायनामिक रंग"),
    "Edit": MessageLookupByLibrary.simpleMessage("संपादित करें"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट संपादित करें",
    ),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "इक्वलाइज़र सक्षम करें",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक इतिहास सक्षम करें",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "खोज इतिहास सक्षम करें",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "विज़िटर आईडी दर्ज करें",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("इक्वलाइज़र"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "मिनी प्लेयर बंद करें",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("पसंदीदा"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage("फीचर अनुरोध"),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage("फ़ाइल नहीं मिली"),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "अवधि से फ़िल्टर करें",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "स्रोत से फ़िल्टर करें",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage(
      "प्रकार से फ़िल्टर करें",
    ),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड की गई फ़ाइलें खोजें?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("मुफ़्त संगीत"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 मिनट"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "बिना अंतराल प्लेबैक",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "गानों के बीच कोई अंतराल नहीं। रीस्टार्ट के बाद लागू होता है।",
    ),
    "General": MessageLookupByLibrary.simpleMessage("सामान्य"),
    "Genre": MessageLookupByLibrary.simpleMessage("शैली"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage("डाउनलोड पर जाएँ"),
    "Google_Account": MessageLookupByLibrary.simpleMessage("गूगल अकाउंट"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("ग्यावुन"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड विफल।",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage("डाउनलोड की गई फ़ाइल गुम है।"),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "फ़ाइल गुम है।",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "स्थानीय फ़ाइल गुम है।",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage("बोल छिपाएं"),
    "High": MessageLookupByLibrary.simpleMessage("उच्च"),
    "History": MessageLookupByLibrary.simpleMessage("इतिहास"),
    "Home": MessageLookupByLibrary.simpleMessage("होम"),
    "Import": MessageLookupByLibrary.simpleMessage("आयात करें"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट आयात करें",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("जारी है"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage("1 समस्या मिली।"),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "devportal.jamendo.com पर मुफ़्त क्लाइंट ID बनाएँ, फिर उसे यहाँ पेस्ट करें।",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "Jamendo क्लाइंट ID",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo को मुफ़्त क्लाइंट ID चाहिए। devportal.jamendo.com पर एक बनाएँ, फिर उसे यहाँ जोड़ें।",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("झेलम कॉर्प"),
    "Language": MessageLookupByLibrary.simpleMessage("भाषा"),
    "Library": MessageLookupByLibrary.simpleMessage("लाइब्रेरी"),
    "Library_Health": MessageLookupByLibrary.simpleMessage(
      "लाइब्रेरी स्वास्थ्य",
    ),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "कोई गुम फ़ाइल, खराब डाउनलोड या डुप्लिकेट गाना नहीं मिला।",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "आपकी लाइब्रेरी ठीक लग रही है।",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("फ़ाइलें लिंक करें"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "मेल खाती फ़ाइलें लिंक करें?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("और लोड करें"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("स्थानीय फ़ाइलें"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "लाउडनेस और इक्वलाइज़र",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage(
      "लाउडनेस एन्हांसर",
    ),
    "Low": MessageLookupByLibrary.simpleMessage("निम्न"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage("कश्मीर में बना"),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Gyawun से डेटा लाएँ",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Gyawun बैकअप से पसंदीदा, प्लेलिस्ट, इतिहास, सेटिंग्स और डाउनलोड रिकॉर्ड आयात करें",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("मिनी प्लेयर"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "गुम स्थानीय गाना हटा दिया गया।",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट से गुम गाने हटा दिए गए।",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("अधिक विकल्प"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun से"),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "होम पर अपने देश का संगीत पहले दिखाएँ",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "मेरे देश का संगीत पहले",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("नाम"),
    "Next": MessageLookupByLibrary.simpleMessage("अगला"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("अगला गाना"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("अगला"),
    "No": MessageLookupByLibrary.simpleMessage("नहीं"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "इस फ़ोल्डर में कोई ऑडियो फ़ाइल नहीं मिली।",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage("कोई फ़ाइल पथ नहीं।"),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "इंटरनेट कनेक्शन नहीं है",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("कोई बोल नहीं"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "कोई मेल खाती डाउनलोड की गई फ़ाइल नहीं मिली।",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "कोई ऑफ़लाइन गाना उपलब्ध नहीं",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "इस खोज के लिए कोई गाना नहीं मिला।",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "इन फ़िल्टर के लिए कोई स्टेशन नहीं मिला।",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "आप ऑफ़लाइन हैं। इस गाने के लिए कोई सहेजे गए बोल नहीं हैं।",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("अभी नहीं"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "यहाँ दिखाने के लिए कुछ नहीं है।",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("अभी चल रहा है"),
    "Off": MessageLookupByLibrary.simpleMessage("बंद"),
    "On": MessageLookupByLibrary.simpleMessage("चालू"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage(
      "VLC में खोला जा रहा है...",
    ),
    "Organisation": MessageLookupByLibrary.simpleMessage("संगठन"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("अन्य परिणाम"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("10 मिनट से अधिक"),
    "Pause": MessageLookupByLibrary.simpleMessage("रोकें"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage("डाउनलोड रोकें"),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage(
      "UPI के साथ भुगतान करें",
    ),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage("भुगतान के तरीके"),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "व्यक्तिगत सामग्री",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("चलाएँ"),
    "Play_All": MessageLookupByLibrary.simpleMessage("सभी चलाएँ"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("सभी चलाएँ"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "पहले डाउनलोड चलाएँ",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड की गई कॉपी मौजूद हो तो उसे चलाएँ। मोबाइल डेटा बचता है।",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("VLC में चलाएँ"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("अगला चलाएं"),
    "Playback": MessageLookupByLibrary.simpleMessage("प्लेबैक"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक और डाउनलोड",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक इतिहास हटाया गया",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "प्लेबैक और खोज इतिहास",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("प्लेयर"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("प्लेलिस्ट"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("प्लेलिस्ट का नाम"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट उपलब्ध नहीं है",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("प्लेलिस्ट"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("30 सेकंड का प्रीव्यू"),
    "Previous": MessageLookupByLibrary.simpleMessage("पिछला"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("पिछला गाना"),
    "Privacy": MessageLookupByLibrary.simpleMessage("गोपनीयता"),
    "Progress": MessageLookupByLibrary.simpleMessage("प्रगति"),
    "Queued": MessageLookupByLibrary.simpleMessage("कतार में"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("रेडियो"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage("हाल की खोजें"),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage("रिमोट सर्वर"),
    "Remove": MessageLookupByLibrary.simpleMessage("हटाएं"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "क्या आप वाकई सभी इतिहास साफ़ करना चाहते हैं?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "1 खराब डाउनलोड हटाएँ?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "खराब डाउनलोड हटाएँ",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("कॉपी हटाएँ"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "1 डुप्लिकेट डाउनलोड हटाएँ?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "पसंदीदा से हटाएं",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "लाइब्रेरी से हटाएं",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "क्या आप वाकई इसे YT संगीत से हटाना चाहते हैं?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "क्या आप वाकई इसे हटाना चाहते हैं?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage("गुम गाने हटाएँ"),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "इस गुम स्थानीय गाने को कैश से हटाएँ?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "1 खराब डाउनलोड हटाया गया।",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "1 डुप्लिकेट डाउनलोड हटाया गया।",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("नाम बदलें"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट का नाम बदलें",
    ),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "स्थानीय फ़ोल्डर फिर से स्कैन करें",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "विज़िटर आईडी रीसेट करें",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("पुनर्स्थापित"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Music Jester या Gyawun का बैकअप पुनर्स्थापित करें",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "इस बैकअप को पुनर्स्थापित करें?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "डेटा बहाल नहीं हो सका",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "गुम गाने बहाल करें",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "डेटा सफलतापूर्वक बहाल हुआ",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "गुम गाने बहाल हो रहे हैं...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage(
      "डाउनलोड फिर शुरू करें",
    ),
    "Retry": MessageLookupByLibrary.simpleMessage("फिर कोशिश करें"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "1 विफल डाउनलोड फिर शुरू करें",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "1 विफल डाउनलोड फिर शुरू हो रहा है।",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "लिखने के लिए अपने डिवाइस को घुमाएँ।",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("सहेजें"),
    "Saved": MessageLookupByLibrary.simpleMessage("सहेजे गए"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage("सहेजी गई कतारें"),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "सहेजी गई प्लेबैक कतारें जारी रखें या हटाएँ",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "चलाए गए गानों का रिकॉर्ड रखें",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("खोजें"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "स्थानीय फ़ाइलों, डाउनलोड, स्ट्रीमिंग और रिमोट सर्वर में खोजें।",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage("ग्यावुन खोजें"),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "खोज इतिहास हटाया गया",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "गाने, कलाकार या शैलियाँ खोजें",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage("खोज सेटिंग्स"),
    "Search_Songs": MessageLookupByLibrary.simpleMessage("गाने खोजें"),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "एक्सेंट रंग चुनें",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage("बैकअप चुनें"),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "प्लेलिस्ट आइकन चुनें",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("सेवाएँ"),
    "Settings": MessageLookupByLibrary.simpleMessage("सेटिंग्स"),
    "Share": MessageLookupByLibrary.simpleMessage("साझा करें"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("शेख हाजिक"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("कम दिखाएं"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage("बोल दिखाएं"),
    "Show_More": MessageLookupByLibrary.simpleMessage("और दिखाएं"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage("कतार दिखाएं"),
    "Shuffle": MessageLookupByLibrary.simpleMessage("शफल"),
    "Skip": MessageLookupByLibrary.simpleMessage("छोड़ें"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("चुप्पी छोड़ें"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "ऑफ़लाइन रहने पर छोड़ा गया।",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage("स्लीप टाइमर"),
    "Song_History": MessageLookupByLibrary.simpleMessage("गानों का इतिहास"),
    "Songs": MessageLookupByLibrary.simpleMessage("गाने"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "गाने जल्द ही बजना शुरू हो जाएंगे।",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("सोर्स कोड"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("रेडियो शुरू करें"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "स्टोरेज और गोपनीयता",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("स्ट्रीमिंग"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "स्ट्रीमिंग गुणवत्ता",
    ),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("सब्सक्रिप्शन"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "को-फ़ी पर मुझे समर्थन दें",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("टेलीग्राम"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("डार्क मोड"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("जेस्टर ग्रीन"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("लाइट मोड"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage("मिडनाइट ब्लू"),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("थीम मोड"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("रोज़ पिंक"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("रॉयल वायलेट"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage("सनसेट ऑरेंज"),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "सिस्टम डिफ़ॉल्ट",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "थीम, लेआउट और विज़ुअल स्टाइल",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("शीर्ष परिणाम"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 ट्रैक"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage(
      "गीतों का अनुवाद करें",
    ),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "खोजने के लिए एक स्रोत चालू करें।",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("3 मिनट से कम"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("अज्ञात शीर्षक"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "स्थानीय गानों की सूची अपडेट करें।",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("संस्करण"),
    "Videos": MessageLookupByLibrary.simpleMessage("वीडियो"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "इक्वलाइज़र देखने के लिए एक गाना चलाएँ।",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage("विज़िटर आईडी"),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("विंडो प्रभाव"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YT संगीत"),
    "Yes": MessageLookupByLibrary.simpleMessage("हाँ"),
    "nSongs": m39,
  };
}
