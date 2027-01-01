// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a tr locale. All the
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
  String get localeName => 'tr';

  static String m0(path) => "Zaten İndirilenler\'de: ${path}";

  static String m1(path) => "Zaten Yerel dosyalarda: ${path}";

  static String m2(option) => "Herhangi bir ${option}";

  static String m3(count) => "Bozuk indirmeler (${count})";

  static String m4(option) => "${option} seç";

  static String m5(source) =>
      "${source} yüklenemedi. Bağlantınızı kontrol edin.";

  static String m6(option) => "${option} listesi yüklenemedi.";

  static String m7(country) => "${country} (otomatik)";

  static String m8(count) =>
      "İndirme başladı. Zaten İndirilenler veya Yerel dosyalarda: ${count}";

  static String m9(count) => "İndirilen ${count} parça yeniden bağlandı.";

  static String m10(count) => "Yinelenen şarkılar (${count})";

  static String m11(label) => "Filtrele: ${label}";

  static String m12(count) => "Bu klasörde indirilen ${count} parça bulundu.";

  static String m13(count) => "${count} sorun bulundu.";

  static String m14(count) => "Yerel klasör yenilendi. ${count} şarkı.";

  static String m15(count) =>
      "${Intl.plural(count, zero: '0 eşleşme', one: '1 eşleşme', other: '${count} eşleşme')}";

  static String m16(count) =>
      "${count} indirilen parça eski klasörlerinde değil. Dosyaların şimdi bulunduğu klasörü seçin veya bu adımı atlayıp daha sonra tekrar indirin.";

  static String m17(count) => "Eksik yerel dosyalar (${count})";

  static String m18(country) => "${country} müziği";

  static String m19(country) => "Ana sayfada önce ${country} müziğini göster";

  static String m20(source) => "${source} içinde eşleşme yok.";

  static String m21(source) => "Bu filtrelerle ${source} içinde eşleşme yok.";

  static String m22(count) =>
      "Yeni indirme yok. Zaten İndirilenler veya Yerel dosyalarda: ${count}";

  static String m23(query) => "\"${query}\" ile eşleşen şarkı yok.";

  static String m24(count) => "Eksik şarkısı olan çalma listeleri (${count})";

  static String m25(count) => "Kuyrukta (${count})";

  static String m26(count) => "${count} bozuk indirme kaldırılsın mı?";

  static String m27(count) => "${count} yinelenen indirme kaldırılsın mı?";

  static String m28(count, playlist) =>
      "\"${playlist}\" listesinden ${count} eksik şarkı kaldırılsın mı?";

  static String m29(playlist) =>
      "\"${playlist}\" listesinden 1 eksik şarkı kaldırılsın mı?";

  static String m30(count) => "${count} bozuk indirme kaldırıldı.";

  static String m31(count) => "${count} yinelenen indirme kaldırıldı.";

  static String m32(count) => "${count} başarısız indirmeyi yeniden dene";

  static String m33(count) => "${count} başarısız indirme yeniden deneniyor.";

  static String m34(count) => "${count} saniye";

  static String m35(count) =>
      "${Intl.plural(count, zero: '0 şarkı', one: '1 şarkı', other: '${count} şarkı')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'Şarkı bulunamadı.', one: '1 şarkı bulundu.', other: '${count} şarkı bulundu.')}";

  static String m37(count) => "${count} parça";

  static String m38(source) => "Aramak için ${source} kaynağını açın.";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'Şarkı Yok', one: '1 Şarkı', other: '${count} Şarkı')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("Hakkında"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Vurgu rengi"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage(
      "İstemci kimliği ekle",
    ),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "Favorilere Ekle",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage("Kütüphaneye Ekle"),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage(
      "Çalma Listesine Ekle",
    ),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage("Kuyruğa Ekle"),
    "Album": MessageLookupByLibrary.simpleMessage("Albüm"),
    "Albums": MessageLookupByLibrary.simpleMessage("Albümler"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("Tüm kaynaklar"),
    "All_Types": MessageLookupByLibrary.simpleMessage("Tüm türler"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "Bu şarkı zaten İndirilenler\'de indiriliyor.",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("AMOLED siyah"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("Herhangi bir ülke"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("Herhangi bir tür"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("Herhangi bir dil"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Herhangi bir süre"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage("Uygulama klasörü"),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "Uygulama bilgileri, lisans ve bağlantılar",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("Uygulama teması"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Tema"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Görünüm"),
    "Artists": MessageLookupByLibrary.simpleMessage("Sanatçılar"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Ses ve Yeniden Oynatma",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "Ses efektleri ve oynatma",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Benzer şarkıları otomatik çal",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Geri"),
    "Backup": MessageLookupByLibrary.simpleMessage("Yedekle"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Yedekle ve Geri Yükle",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "Yedekleme ve depolama",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "Bu yedek şunları içerir:",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "Yedekler favorileri, çalma listelerini, geçmişi, arama ayarlarını, şarkı sözlerinin zamanlamasını ve indirme kayıtlarını içerir. Last.fm anahtarlarınızı veya uygulama klasörü yolunuzu içermez. Geri yüklemeden sonra dosyalar mevcut klasörünüzde kalır. Eksik indirmeleri yeni klasörlerini seçerek yeniden bulabilirsiniz.",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "Veriler yedeklenemedi",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "Yedekleme, geri yükleme ve taşıma",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Yedekleme başarıyla yapıldı:",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Gyawun un düzgün çalışması için pil optimizasyonunu devre dışı bırakmak için buraya tıklayın",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Pil Optimizasyonu Tespit Edildi",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Hata Raporu"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage(
      "Bana Bir Kahve Al",
    ),
    "Cancel": MessageLookupByLibrary.simpleMessage("İptal"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "Tekrar modunu değiştir",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Tekrar kontrol et"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Güncellemeleri Kontrol Et",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Uygulama temasını seç",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Ülke seç"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "İndirme kalitesi seç",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Klasör seç"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("Tür seç"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage("Dil seç"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Önce yerel bir müzik klasörü seçin.",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Yayın kalitesi seç",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Tema seç"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("Klasörü kaldır"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Son aramaları temizle",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("Aramayı temizle"),
    "Client_Id": MessageLookupByLibrary.simpleMessage("İstemci kimliği"),
    "Close": MessageLookupByLibrary.simpleMessage("Kapat"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("Oynatıcıyı kapat"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Onayla"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "Bunları silmek istediğinizden emin misiniz?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("İçerik"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "İçerik bölgesi, dil ve ses kalitesi",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "Oynatmaya devam edilsin mi?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("Katkıda Bulunanlar"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "Panoya Kopyalandı",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "Kitaplık denetlenemedi.",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "Bu onarım tamamlanamadı.",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "Bu tür yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin.",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "Daha fazla öğe yüklenemedi.",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "Bu sayfa yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin.",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "Radyo istasyonları yüklenemedi. Bağlantınızı kontrol edin.",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "Bu şarkı yüklenemedi.",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "VLC açılamadı.",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "Bu parça çalınamadı.",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "Bu klasör taranamadı.",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "Bu ayar güncellenemedi.",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("Ülke"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("Oluştur"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage(
      "Çalma Listesi Oluştur",
    ),
    "Crossfade": MessageLookupByLibrary.simpleMessage("Çapraz geçiş"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "Bir şarkının sonunu kısıp sonrakinin başını yükselt",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "İndirme Kalitesi",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage(
      "Tüm şarkıları sil",
    ),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Bu kayıtları İndirilenler\'den sil.",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "Bu öğeyi silmek istediğinizden emin misiniz?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Yeniden Oynatma Geçmişini Sil",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Yeniden Oynatma Geçmişini silmek istediğinizden emin misiniz.",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "Kaydedilen kuyruğu sil",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "Arama Geçmişini Sil",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "Arama Geçmişini silmek istediğinizden emin misiniz.",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage(
      "Şarkılar siliniyor...",
    ),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "Ülkemi otomatik algıla",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "İçerik ülkesi için bu cihazın bölgesini kullan",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("Geliştirici"),
    "Donate": MessageLookupByLibrary.simpleMessage("Bağış Yap"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "Gyawun un geliştirilmesini destekleyin",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("Tamam"),
    "Download": MessageLookupByLibrary.simpleMessage("İndir"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "İndirme başarısız. Tekrar denemek için dokunun",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage("Şarkıyı indir"),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "İndirme başladı...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("İndirildi"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("İndiriliyor"),
    "Downloads": MessageLookupByLibrary.simpleMessage("İndirilenler"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage("Dinamik Renkler"),
    "Edit": MessageLookupByLibrary.simpleMessage("Düzenle"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage(
      "Çalma listesini düzenle",
    ),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Ekolayzeri Etkinleştir",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Yeniden Oynatma Geçmişini Etkinleştir",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "Arama Geçmişini Etkinleştir",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Ziyaretçi Kimliği Girin",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("Ekolayzer"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "Mini oynatıcıdan çık",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("Favoriler"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage("Özellik İsteği"),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage("Dosya bulunamadı"),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "Süreye göre filtrele",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "Kaynağa göre filtrele",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage(
      "Türe göre filtrele",
    ),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "İndirilen dosyaları bulmak ister misiniz?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("Ücretsiz müzik"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 dk"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Kesintisiz oynatma",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Şarkılar arasında boşluk olmaz. Yeniden başlatmadan sonra geçerli olur.",
    ),
    "General": MessageLookupByLibrary.simpleMessage("Genel"),
    "Genre": MessageLookupByLibrary.simpleMessage("Tür"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage(
      "İndirilenler\'e git",
    ),
    "Google_Account": MessageLookupByLibrary.simpleMessage("Google Hesabı"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "İndirme başarısız.",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage("İndirilen dosya eksik."),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Dosya eksik.",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Yerel dosya eksik.",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Şarkı sözlerini gizle",
    ),
    "High": MessageLookupByLibrary.simpleMessage("Yüksek"),
    "History": MessageLookupByLibrary.simpleMessage("Geçmiş"),
    "Home": MessageLookupByLibrary.simpleMessage("Ana Sayfa"),
    "Import": MessageLookupByLibrary.simpleMessage("İçe Aktar"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "Çalma Listesi İçe Aktar",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("Devam ediyor"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "1 sorun bulundu.",
    ),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "devportal.jamendo.com adresinden ücretsiz bir istemci kimliği oluşturun, sonra buraya yapıştırın.",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "Jamendo istemci kimliği",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo ücretsiz bir istemci kimliği gerektirir. devportal.jamendo.com adresinden bir tane oluşturun, sonra buraya ekleyin.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Dil"),
    "Library": MessageLookupByLibrary.simpleMessage("Kitaplık"),
    "Library_Health": MessageLookupByLibrary.simpleMessage("Kitaplık sağlığı"),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "Eksik dosya, bozuk indirme veya yinelenen şarkı bulunamadı.",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "Kitaplığınız sağlıklı görünüyor.",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("Dosyaları bağla"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "Eşleşen dosyalar bağlansın mı?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("Daha fazla yükle"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("Yerel dosyalar"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Ses Yüksekliği ve Ekolayzer",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage("Ses Yükseltici"),
    "Low": MessageLookupByLibrary.simpleMessage("Düşük"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage(
      "Keşmir de Yapıldı",
    ),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Gyawun\'dan içe aktar",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Bir Gyawun yedeğinden favorileri, çalma listelerini, geçmişi, ayarları ve indirme kayıtlarını içe aktarın",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini oynatıcı"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Eksik yerel şarkı kaldırıldı.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Eksik şarkılar çalma listesinden kaldırıldı.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Diğer seçenekler"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Gyawun\'dan geçiş",
    ),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Ana sayfada önce ülkenizin müziğini göster",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Önce ülkemden müzik",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("İsim"),
    "Next": MessageLookupByLibrary.simpleMessage("Sonraki"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("Sonraki şarkı"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Sıradaki"),
    "No": MessageLookupByLibrary.simpleMessage("Hayır"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "Bu klasörde ses dosyası bulunamadı.",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage("Dosya yolu yok."),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "İnternet bağlantısı yok",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("Şarkı sözü yok"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "Eşleşen indirilmiş dosya bulunamadı.",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "Çevrimdışı şarkı yok",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "Bu arama için şarkı bulunamadı.",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "Bu filtrelerle istasyon bulunamadı.",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "Çevrimdışısınız. Bu şarkı için kayıtlı şarkı sözü yok.",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("Şimdi değil"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "Burada gösterilecek bir şey yok.",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Şimdi çalıyor"),
    "Off": MessageLookupByLibrary.simpleMessage("Kapalı"),
    "On": MessageLookupByLibrary.simpleMessage("Açık"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage(
      "VLC\'de açılıyor...",
    ),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organizasyon"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Diğer sonuçlar"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage(
      "10 dakikadan fazla",
    ),
    "Pause": MessageLookupByLibrary.simpleMessage("Duraklat"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage(
      "İndirmeyi duraklat",
    ),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage("UPI ile Öde"),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage("Ödeme Yöntemleri"),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "Kişiselleştirilmiş İçerik",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("Çal"),
    "Play_All": MessageLookupByLibrary.simpleMessage("Tümünü çal"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("Tümünü çal"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "Önce indirilenleri çal",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "İndirilen kopya varsa onu kullan. Mobil veriyi korur.",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("VLC\'de oynat"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("Sonraki Oynat"),
    "Playback": MessageLookupByLibrary.simpleMessage("Oynatma"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "Oynatma ve indirme",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Yeniden Oynatma Geçmişi Silindi",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "Oynatma ve arama geçmişi",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Oynatıcı"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Çalma listesi"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Çalma Listesi Adı"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Çalma listesi kullanılamıyor",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Çalma Listeleri"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("30 sn önizleme"),
    "Previous": MessageLookupByLibrary.simpleMessage("Önceki"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("Önceki şarkı"),
    "Privacy": MessageLookupByLibrary.simpleMessage("Gizlilik"),
    "Progress": MessageLookupByLibrary.simpleMessage("İlerleme"),
    "Queued": MessageLookupByLibrary.simpleMessage("Kuyrukta"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("Radyo"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage("Son aramalar"),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage("Uzak sunucular"),
    "Remove": MessageLookupByLibrary.simpleMessage("Kaldır"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "Tüm geçmişi temizlemek istediğinizden emin misiniz?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "1 bozuk indirme kaldırılsın mı?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "Bozuk indirmeleri kaldır",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Kopyayı kaldır"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "1 yinelenen indirme kaldırılsın mı?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "Favorilerden Çıkar",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "Kütüphaneden Çıkar",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "YTMüzikten kaldırmak istediğinizden emin misiniz?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "Kaldırmak istediğinizden emin misiniz?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage("Eksikleri kaldır"),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "Bu eksik yerel şarkı önbellekten kaldırılsın mı?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "1 bozuk indirme kaldırıldı.",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "1 yinelenen indirme kaldırıldı.",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("Yeniden Adlandır"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage(
      "Çalma Listesini Yeniden Adlandır",
    ),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "Yerel klasörü yeniden tara",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Ziyaretçi Kimliğini Sıfırla",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("Geri Yükle"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Music Jester veya Gyawun yedeğini geri yükle",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "Bu yedek geri yüklensin mi?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "Veriler geri yüklenemedi",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Eksik şarkıları geri yükle",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "Veriler başarıyla geri yüklendi",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Eksik şarkılar geri yükleniyor...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage("İndirmeyi sürdür"),
    "Retry": MessageLookupByLibrary.simpleMessage("Tekrar dene"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "1 başarısız indirmeyi yeniden dene",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "1 başarısız indirme yeniden deneniyor.",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "Yazmak için cihazınızı döndürün.",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("Kaydet"),
    "Saved": MessageLookupByLibrary.simpleMessage("Kaydedilenler"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage(
      "Kaydedilen kuyruklar",
    ),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "Kaydedilen oynatma kuyruklarını sürdür veya sil",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "Çalınan parçaları kaydet",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("Ara"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Yerel dosyalarda, indirilenlerde, akışta ve uzak sunucularda ara.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun Ara"),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Arama Geçmişi Silindi",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "Şarkı, sanatçı veya tür ara",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage("Arama Ayarları"),
    "Search_Songs": MessageLookupByLibrary.simpleMessage("Şarkı ara"),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Vurgu rengini seç",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage("Yedeği Seç"),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Çalma listesi simgesini seç",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("Hizmetler"),
    "Settings": MessageLookupByLibrary.simpleMessage("Ayarlar"),
    "Share": MessageLookupByLibrary.simpleMessage("Paylaş"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Daha Az Göster"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Şarkı sözlerini göster",
    ),
    "Show_More": MessageLookupByLibrary.simpleMessage("Daha Fazla Göster"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage("Kuyruğu göster"),
    "Shuffle": MessageLookupByLibrary.simpleMessage("Karıştır"),
    "Skip": MessageLookupByLibrary.simpleMessage("Atla"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("Sessizliği Atla"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "Çevrimdışıyken atlandı.",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage("Uyku Zamanlayıcı"),
    "Song_History": MessageLookupByLibrary.simpleMessage("Şarkı geçmişi"),
    "Songs": MessageLookupByLibrary.simpleMessage("Şarkılar"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Şarkılar yakında çalmaya başlayacak.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Kaynak Kodu"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Radyo Başlat"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "Depolama ve gizlilik",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("Akış"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage("Yayın Kalitesi"),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("Abonelikler"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "Ko-fi üzerinden bana destek ol",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("Telegram"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("Koyu mod"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("Jester Yeşili"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("Açık mod"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage("Gece Mavisi"),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("Tema Modu"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("Gül Pembesi"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("Kraliyet Moru"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage(
      "Gün Batımı Turuncusu",
    ),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "Sistem varsayılanı",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "Temalar, düzen ve görsel stil",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("En iyi sonuçlar"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 parça"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage(
      "Şarkı sözlerini çevir",
    ),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Aramak için bir kaynak açın.",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("3 dakikadan az"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("Bilinmeyen başlık"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "Yerel şarkı listesini güncelle.",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("Versiyon"),
    "Videos": MessageLookupByLibrary.simpleMessage("Videolar"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Ekolayzeri görmek için bir şarkı çalın.",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage("Ziyaretçi Kimliği"),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("Pencere Efekti"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YTMüzik"),
    "Yes": MessageLookupByLibrary.simpleMessage("Evet"),
    "nSongs": m39,
  };
}
