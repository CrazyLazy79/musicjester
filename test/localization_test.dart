import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/generated/l10n.dart';

const _locales = ['es', 'fr', 'hi', 'it', 'tr', 'ur'];

const _newKeys = [
  'General',
  'Services',
  'Storage_Privacy',
  'Privacy',
  'Themes_Layout_Visual_Style',
  'Audio_Effects_Playback',
  'Content_Region_Language_Quality',
  'Scrobble_Played_Tracks',
  'Backup_And_Storage',
  'Backup_Restore_Migrate',
  'Playback_Search_History',
  'App_Info_License_Links',
  'Could_Not_Load_Song',
  'Could_Not_Update_Setting',
  'Could_Not_Load_More',
  'Clear_Folder',
  'Songs_Found',
  'Could_Not_Scan_Folder',
  'Search_Songs',
  'Matches_Count',
  'Songs_Count',
  'No_Audio_Files_Found',
  'No_Songs_Match',
  'Free_Music',
  'Search_Online_Hint',
  'Search',
  'Could_Not_Load_Online',
  'Could_Not_Play_Track',
  'Jamendo_Client_Id_Title',
  'Jamendo_Client_Id_Help',
  'Client_Id',
  'Add_Client_Id',
  'Jamendo_Needs_Client_Id',
  'No_Online_Songs_Found',
  'Preview_30s',
  'Radio',
  'Genre',
  'Could_Not_Load_Radio',
  'No_Radio_Stations',
  'Filter_By',
  'Choose_Option',
  'Could_Not_Load_Option_List',
  'Any_Option',
  'Playback',
  'Playback_And_Download',
  'Choose_Language',
  'Choose_Streaming_Quality',
  'Choose_Download_Quality',
  'Choose_Genre',
  'Library',
  'No_Lyrics',
  'No_Saved_Lyrics_Offline',
  'Nothing_To_Show_Here',
  'Could_Not_Load_Page',
  'Could_Not_Load_Genre',
  'Pause_Download',
  'Load_More',
  'Close_Player',
  'Show_Queue',
  'Show_Lyrics',
  'Hide_Lyrics',
  'Previous_Song',
  'Next_Song',
  'Change_Repeat_Mode',
  'Download_Song',
  'Already_In_Downloads',
  'Already_In_Local_Files',
  'Already_Downloading',
  'No_New_Downloads_Already_Owned',
  'Download_Started_Already_Owned',
  'Play_In_VLC',
  'Opening_In_VLC',
  'Could_Not_Open_VLC',
  'Any_Country',
  'Any_Genre',
  'Any_Language',
];

const _sameAsEnglish = {
  'es': {'General', 'Radio'},
  'fr': {'Services', 'Radio', 'Genre'},
  'it': {'Privacy', 'Radio'},
};

const _pluralSamples = {
  'en': ['No songs found.', '1 song found.', '2 songs found.', '2 matches'],
  'es': [
    'No se encontraron canciones.',
    'Se encontró 1 canción.',
    'Se encontraron 2 canciones.',
    '2 coincidencias',
  ],
  'fr': [
    'Aucun titre trouvé.',
    '1 titre trouvé.',
    '2 titres trouvés.',
    '2 correspondances',
  ],
  'hi': ['कोई गाना नहीं मिला।', '1 गाना मिला।', '2 गाने मिले।', '2 मिलान'],
  'it': [
    'Nessun brano trovato.',
    '1 brano trovato.',
    '2 brani trovati.',
    '2 corrispondenze',
  ],
  'tr': [
    'Şarkı bulunamadı.',
    '1 şarkı bulundu.',
    '2 şarkı bulundu.',
    '2 eşleşme',
  ],
  'ur': ['کوئی گانا نہیں ملا۔', '1 گانا ملا۔', '2 گانے ملے۔', '2 مماثلت'],
};

// Services, Search, Could_Not_Load_Page, Load_More, No_Lyrics,
// No_Saved_Lyrics_Offline.
const _plainSamples = {
  'en': [
    'Services',
    'Search',
    'Could not load this page. Check your connection and try again.',
    'Load More',
    'No Lyrics',
    'You are offline. No saved lyrics for this song.',
  ],
  'es': [
    'Servicios',
    'Buscar',
    'No se pudo cargar esta página. Comprueba tu conexión e inténtalo de nuevo.',
    'Cargar más',
    'Sin letras',
    'Estás sin conexión. No hay letras guardadas para esta canción.',
  ],
  'fr': [
    'Services',
    'Rechercher',
    'Impossible de charger cette page. Vérifiez votre connexion et réessayez.',
    'Charger plus',
    'Aucune parole',
    'Vous êtes hors ligne. Aucune parole enregistrée pour ce titre.',
  ],
  'hi': [
    'सेवाएँ',
    'खोजें',
    'यह पृष्ठ लोड नहीं हो सका। अपना कनेक्शन जाँचें और फिर कोशिश करें।',
    'और लोड करें',
    'कोई बोल नहीं',
    'आप ऑफ़लाइन हैं। इस गाने के लिए कोई सहेजे गए बोल नहीं हैं।',
  ],
  'it': [
    'Servizi',
    'Cerca',
    'Impossibile caricare questa pagina. Controlla la connessione e riprova.',
    'Carica altro',
    'Nessun testo',
    'Sei offline. Nessun testo salvato per questo brano.',
  ],
  'tr': [
    'Hizmetler',
    'Ara',
    'Bu sayfa yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin.',
    'Daha fazla yükle',
    'Şarkı sözü yok',
    'Çevrimdışısınız. Bu şarkı için kayıtlı şarkı sözü yok.',
  ],
  'ur': [
    'خدمات',
    'تلاش کریں',
    'یہ صفحہ لوڈ نہیں ہو سکا۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔',
    'مزید لوڈ کریں',
    'کوئی بول نہیں',
    'آپ آف لائن ہیں۔ اس گانے کے لیے کوئی محفوظ بول نہیں ہیں۔',
  ],
};

Map<String, dynamic> _readArb(String code) {
  final raw = File('lib/l10n/intl_$code.arb').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

Set<String> _placeholders(String message) {
  return RegExp(
    r'\{([a-zA-Z_][a-zA-Z0-9_]*)\s*[,}]',
  ).allMatches(message).map((match) => match.group(1)!).toSet();
}

void main() {
  test('all ARB files have the same keys and placeholders', () {
    final en = _readArb('en');
    final enKeys = en.keys.where((key) => !key.startsWith('@')).toSet();

    for (final code in _locales) {
      final data = _readArb(code);
      final keys = data.keys.where((key) => !key.startsWith('@')).toSet();
      expect(keys, enKeys, reason: code);

      for (final key in enKeys) {
        expect(
          _placeholders(data[key] as String),
          _placeholders(en[key] as String),
          reason: '$code $key',
        );
      }
    }
  });

  test('all new keys are translated in every non-English ARB', () {
    final en = _readArb('en');

    for (final code in _locales) {
      final data = _readArb(code);
      final allowedSame = _sameAsEnglish[code] ?? const <String>{};

      for (final key in _newKeys) {
        final value = data[key] as String?;
        expect(value, isNotNull, reason: '$code $key');
        expect(value!.trim(), isNotEmpty, reason: '$code $key');
        if (!allowedSame.contains(key)) {
          expect(value, isNot(en[key]), reason: '$code $key is still English');
        }
      }
    }
  });

  for (final code in ['en', ..._locales]) {
    test('new strings load for $code', () async {
      await S.load(Locale(code));
      final s = S.current;
      final plural = _pluralSamples[code]!;
      final plain = _plainSamples[code]!;

      expect(s.Services, plain[0]);
      expect(s.Search, plain[1]);
      expect(s.Could_Not_Load_Page, plain[2]);
      expect(s.Load_More, plain[3]);
      expect(s.No_Lyrics, plain[4]);
      expect(s.No_Saved_Lyrics_Offline, plain[5]);

      expect(s.Songs_Found(0), plural[0]);
      expect(s.Songs_Found(1), plural[1]);
      expect(s.Songs_Found(2), plural[2]);
      expect(s.Matches_Count(2), plural[3]);
      expect(s.No_Songs_Match('x'), contains('x'));

      expect(s.Jamendo_Needs_Client_Id, contains('devportal.jamendo.com'));
      expect(s.Could_Not_Load_Online('Jamendo'), contains('Jamendo'));
      expect(s.Filter_By('X'), contains('X'));
      expect(s.Choose_Option('X'), contains('X'));
      expect(s.Could_Not_Load_Option_List('X'), contains('X'));
      expect(s.Any_Option('X'), contains('X'));
    });
  }
}
