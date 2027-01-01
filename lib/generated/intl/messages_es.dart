// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a es locale. All the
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
  String get localeName => 'es';

  static String m0(path) => "Ya está en Descargas: ${path}";

  static String m1(path) => "Ya está en Archivos locales: ${path}";

  static String m2(option) => "Cualquier ${option}";

  static String m3(count) => "Descargas dañadas (${count})";

  static String m4(option) => "Elegir ${option}";

  static String m5(source) =>
      "No se pudo cargar ${source}. Comprueba tu conexión.";

  static String m6(option) =>
      "No se pudo cargar la lista de opciones de ${option}.";

  static String m7(country) => "${country} (automático)";

  static String m8(count) =>
      "Descarga iniciada. Ya está en Descargas o Archivos locales: ${count}";

  static String m9(count) =>
      "${count} pistas descargadas se vincularon de nuevo.";

  static String m10(count) => "Canciones duplicadas (${count})";

  static String m11(label) => "Filtrar por ${label}";

  static String m12(count) =>
      "${count} pistas descargadas se encontraron en esa carpeta.";

  static String m13(count) => "Se encontraron ${count} problemas.";

  static String m14(count) => "Carpeta local actualizada. ${count} canciones.";

  static String m15(count) =>
      "${Intl.plural(count, zero: '0 coincidencias', one: '1 coincidencia', other: '${count} coincidencias')}";

  static String m16(count) =>
      "${count} pistas descargadas no están en su carpeta anterior. Elige la carpeta donde están ahora los archivos o salta este paso y descárgalas más tarde.";

  static String m17(count) => "Archivos locales faltantes (${count})";

  static String m18(country) => "Música de ${country}";

  static String m19(country) =>
      "Mostrar música de ${country} primero en Inicio";

  static String m20(source) => "Sin resultados en ${source}.";

  static String m21(source) => "Sin resultados con estos filtros en ${source}.";

  static String m22(count) =>
      "No hay nuevas descargas. Ya está en Descargas o Archivos locales: ${count}";

  static String m23(query) => "Ninguna canción coincide con \"${query}\".";

  static String m24(count) => "Listas con canciones faltantes (${count})";

  static String m25(count) => "En cola (${count})";

  static String m26(count) => "¿Quitar ${count} descargas dañadas?";

  static String m27(count) => "¿Quitar ${count} descargas duplicadas?";

  static String m28(count, playlist) =>
      "¿Quitar ${count} canciones faltantes de \"${playlist}\"?";

  static String m29(playlist) =>
      "¿Quitar 1 canción faltante de \"${playlist}\"?";

  static String m30(count) => "Se quitaron ${count} descargas dañadas.";

  static String m31(count) => "Se quitaron ${count} descargas duplicadas.";

  static String m32(count) => "Reintentar ${count} descargas fallidas";

  static String m33(count) => "Reintentando ${count} descargas fallidas.";

  static String m34(count) => "${count} segundos";

  static String m35(count) =>
      "${Intl.plural(count, zero: '0 canciones', one: '1 canción', other: '${count} canciones')}";

  static String m36(count) =>
      "${Intl.plural(count, zero: 'No se encontraron canciones.', one: 'Se encontró 1 canción.', other: 'Se encontraron ${count} canciones.')}";

  static String m37(count) => "${count} pistas";

  static String m38(source) => "Activa ${source} para buscar.";

  static String m39(count) =>
      "${Intl.plural(count, zero: 'No hay canciones', one: '1 canción', other: '${count} canciones')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("Acerca de"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Color de acento"),
    "Add_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Añadir ID de cliente",
    ),
    "Add_To_Favourites": MessageLookupByLibrary.simpleMessage(
      "Añadir a favoritos",
    ),
    "Add_To_Library": MessageLookupByLibrary.simpleMessage(
      "Añadir a la biblioteca",
    ),
    "Add_To_Playlist": MessageLookupByLibrary.simpleMessage(
      "Añadir a la lista de reproducción",
    ),
    "Add_To_Queue": MessageLookupByLibrary.simpleMessage("Añadir a la cola"),
    "Album": MessageLookupByLibrary.simpleMessage("Álbum"),
    "Albums": MessageLookupByLibrary.simpleMessage("Álbumes"),
    "All_Sources": MessageLookupByLibrary.simpleMessage("Todas las fuentes"),
    "All_Types": MessageLookupByLibrary.simpleMessage("Todos los tipos"),
    "Already_Downloading": MessageLookupByLibrary.simpleMessage(
      "Esta canción ya se está descargando en Descargas.",
    ),
    "Already_In_Downloads": m0,
    "Already_In_Local_Files": m1,
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Negro AMOLED"),
    "Any_Country": MessageLookupByLibrary.simpleMessage("Cualquier país"),
    "Any_Genre": MessageLookupByLibrary.simpleMessage("Cualquier género"),
    "Any_Language": MessageLookupByLibrary.simpleMessage("Cualquier idioma"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Cualquier duración"),
    "Any_Option": m2,
    "App_Folder": MessageLookupByLibrary.simpleMessage(
      "Carpeta de la aplicación",
    ),
    "App_Info_License_Links": MessageLookupByLibrary.simpleMessage(
      "Información de la app, licencia y enlaces",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("Tema de la app"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Tema"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Apariencia"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artistas"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio y reproducción",
    ),
    "Audio_Effects_Playback": MessageLookupByLibrary.simpleMessage(
      "Efectos de audio y reproducción",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Reproducir canciones similares automáticamente",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Atrás"),
    "Backup": MessageLookupByLibrary.simpleMessage("Copia de seguridad"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad y restauración",
    ),
    "Backup_And_Storage": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad y almacenamiento",
    ),
    "Backup_Contains": MessageLookupByLibrary.simpleMessage(
      "Esta copia contiene:",
    ),
    "Backup_Description": MessageLookupByLibrary.simpleMessage(
      "Las copias de seguridad incluyen favoritos, listas, historial, ajustes de búsqueda, sincronización de letras y registros de descargas. No incluyen tus claves de Last.fm ni la ruta de tu carpeta de la aplicación. Después de restaurar, los archivos permanecen en tu carpeta actual. Puedes volver a encontrar las descargas que faltan si eliges su nueva carpeta.",
    ),
    "Backup_Failed": MessageLookupByLibrary.simpleMessage(
      "No se pudieron guardar los datos",
    ),
    "Backup_Restore_Migrate": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad, restauración y migración",
    ),
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad creada correctamente en",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Haz clic aquí para desactivar la optimización de batería para que Gyawun funcione correctamente",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Optimización de batería detectada",
    ),
    "Broken_Downloads_Section": m3,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Reporte de errores"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage("Cómprame un café"),
    "Cancel": MessageLookupByLibrary.simpleMessage("Cancelar"),
    "Change_Repeat_Mode": MessageLookupByLibrary.simpleMessage(
      "Cambiar modo de repetición",
    ),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Comprobar de nuevo"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Buscar actualizaciones",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Elegir tema de la app",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Elegir país"),
    "Choose_Download_Quality": MessageLookupByLibrary.simpleMessage(
      "Elegir calidad de descarga",
    ),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Elegir carpeta"),
    "Choose_Genre": MessageLookupByLibrary.simpleMessage("Elegir género"),
    "Choose_Language": MessageLookupByLibrary.simpleMessage("Elegir idioma"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Elige primero una carpeta de música local.",
    ),
    "Choose_Option": m4,
    "Choose_Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Elegir calidad de transmisión",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Elegir tema"),
    "Clear_Folder": MessageLookupByLibrary.simpleMessage("Quitar carpeta"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Borrar búsquedas recientes",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("Borrar búsqueda"),
    "Client_Id": MessageLookupByLibrary.simpleMessage("ID de cliente"),
    "Close": MessageLookupByLibrary.simpleMessage("Cerrar"),
    "Close_Player": MessageLookupByLibrary.simpleMessage("Cerrar reproductor"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Confirmar"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "¿Seguro que quieres eliminarlos?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Contenido"),
    "Content_Region_Language_Quality": MessageLookupByLibrary.simpleMessage(
      "Región de contenido, idioma y calidad de audio",
    ),
    "Continue_Playback": MessageLookupByLibrary.simpleMessage(
      "¿Continuar la reproducción?",
    ),
    "Contributors": MessageLookupByLibrary.simpleMessage("Colaboradores"),
    "Copied_To_Clipboard": MessageLookupByLibrary.simpleMessage(
      "Copiado al portapapeles",
    ),
    "Could_Not_Check_Library": MessageLookupByLibrary.simpleMessage(
      "No se pudo revisar la biblioteca.",
    ),
    "Could_Not_Finish_Repair": MessageLookupByLibrary.simpleMessage(
      "No se pudo completar esta reparación.",
    ),
    "Could_Not_Load_Genre": MessageLookupByLibrary.simpleMessage(
      "No se pudo cargar este género. Comprueba tu conexión e inténtalo de nuevo.",
    ),
    "Could_Not_Load_More": MessageLookupByLibrary.simpleMessage(
      "No se pudieron cargar más elementos.",
    ),
    "Could_Not_Load_Online": m5,
    "Could_Not_Load_Option_List": m6,
    "Could_Not_Load_Page": MessageLookupByLibrary.simpleMessage(
      "No se pudo cargar esta página. Comprueba tu conexión e inténtalo de nuevo.",
    ),
    "Could_Not_Load_Radio": MessageLookupByLibrary.simpleMessage(
      "No se pudieron cargar las emisoras de radio. Comprueba tu conexión.",
    ),
    "Could_Not_Load_Song": MessageLookupByLibrary.simpleMessage(
      "No se pudo cargar esta canción.",
    ),
    "Could_Not_Open_VLC": MessageLookupByLibrary.simpleMessage(
      "No se pudo abrir VLC.",
    ),
    "Could_Not_Play_Track": MessageLookupByLibrary.simpleMessage(
      "No se pudo reproducir esta pista.",
    ),
    "Could_Not_Scan_Folder": MessageLookupByLibrary.simpleMessage(
      "No se pudo escanear esta carpeta.",
    ),
    "Could_Not_Update_Setting": MessageLookupByLibrary.simpleMessage(
      "No se pudo actualizar este ajuste.",
    ),
    "Country": MessageLookupByLibrary.simpleMessage("País"),
    "Country_Automatic": m7,
    "Create": MessageLookupByLibrary.simpleMessage("Crear"),
    "Create_Playlist": MessageLookupByLibrary.simpleMessage(
      "Crear lista de reproducción",
    ),
    "Crossfade": MessageLookupByLibrary.simpleMessage("Fundido cruzado"),
    "Crossfade_Desc": MessageLookupByLibrary.simpleMessage(
      "Reduce el final de una canción y sube el inicio de la siguiente",
    ),
    "DOwnload_Quality": MessageLookupByLibrary.simpleMessage(
      "Calidad de descarga",
    ),
    "Delete_All_Songs": MessageLookupByLibrary.simpleMessage(
      "Eliminar todas las canciones",
    ),
    "Delete_Broken_Entries_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Elimina estas entradas de Descargas.",
    ),
    "Delete_Item_Message": MessageLookupByLibrary.simpleMessage(
      "¿Estás seguro de que quieres eliminar este elemento?",
    ),
    "Delete_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Eliminar historial de reproducción",
    ),
    "Delete_Playback_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "¿Estás seguro de que quieres eliminar el historial de reproducción?",
        ),
    "Delete_Saved_Queue": MessageLookupByLibrary.simpleMessage(
      "Eliminar cola guardada",
    ),
    "Delete_Search_History": MessageLookupByLibrary.simpleMessage(
      "Eliminar historial de búsqueda",
    ),
    "Delete_Search_History_Confirm_Message":
        MessageLookupByLibrary.simpleMessage(
          "¿Estás seguro de que quieres eliminar el historial de búsqueda?",
        ),
    "Deleting_Songs": MessageLookupByLibrary.simpleMessage(
      "Eliminando canciones...",
    ),
    "Detect_Country_Automatically": MessageLookupByLibrary.simpleMessage(
      "Detectar mi país automáticamente",
    ),
    "Detect_Country_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Usar la región de este dispositivo para el país del contenido",
    ),
    "Developer": MessageLookupByLibrary.simpleMessage("Desarrollador"),
    "Donate": MessageLookupByLibrary.simpleMessage("Donar"),
    "Donate_Message": MessageLookupByLibrary.simpleMessage(
      "Apoya el desarrollo de Gyawun",
    ),
    "Done": MessageLookupByLibrary.simpleMessage("Hecho"),
    "Download": MessageLookupByLibrary.simpleMessage("Descargar"),
    "Download_Failed_Try_Again": MessageLookupByLibrary.simpleMessage(
      "La descarga falló. Toca para intentarlo de nuevo",
    ),
    "Download_Song": MessageLookupByLibrary.simpleMessage("Descargar canción"),
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Descarga iniciada...",
    ),
    "Download_Started_Already_Owned": m8,
    "Downloaded": MessageLookupByLibrary.simpleMessage("Descargado"),
    "Downloaded_Tracks_Linked_Again": m9,
    "Downloading": MessageLookupByLibrary.simpleMessage("Descargando"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Descargas"),
    "Duplicate_Songs_Section": m10,
    "Dynamic_Colors": MessageLookupByLibrary.simpleMessage("Colores dinámicos"),
    "Edit": MessageLookupByLibrary.simpleMessage("Editar"),
    "Edit_Playlist": MessageLookupByLibrary.simpleMessage("Editar lista"),
    "Enable_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Activar ecualizador",
    ),
    "Enable_Playback_History": MessageLookupByLibrary.simpleMessage(
      "Activar historial de reproducción",
    ),
    "Enable_Search_History": MessageLookupByLibrary.simpleMessage(
      "Activar historial de búsqueda",
    ),
    "Enter_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Introducir ID de visitante",
    ),
    "Equalizer": MessageLookupByLibrary.simpleMessage("Ecualizador"),
    "Exit_Mini_Player": MessageLookupByLibrary.simpleMessage(
      "Salir del mini reproductor",
    ),
    "Favourites": MessageLookupByLibrary.simpleMessage("Favoritos"),
    "Feature_Request": MessageLookupByLibrary.simpleMessage(
      "Solicitud de características",
    ),
    "File_Not_Found": MessageLookupByLibrary.simpleMessage(
      "Archivo no encontrado",
    ),
    "Filter_By": m11,
    "Filter_By_Length": MessageLookupByLibrary.simpleMessage(
      "Filtrar por duración",
    ),
    "Filter_By_Source": MessageLookupByLibrary.simpleMessage(
      "Filtrar por fuente",
    ),
    "Filter_By_Type": MessageLookupByLibrary.simpleMessage("Filtrar por tipo"),
    "Find_Downloaded_Files": MessageLookupByLibrary.simpleMessage(
      "¿Buscar archivos descargados?",
    ),
    "Found_Downloaded_Files_Message": m12,
    "Free_Music": MessageLookupByLibrary.simpleMessage("Música gratuita"),
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Reproducción sin pausas",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Sin pausa entre canciones. Se aplica tras reiniciar.",
    ),
    "General": MessageLookupByLibrary.simpleMessage("General"),
    "Genre": MessageLookupByLibrary.simpleMessage("Género"),
    "Go_To_Downloads": MessageLookupByLibrary.simpleMessage("Ir a Descargas"),
    "Google_Account": MessageLookupByLibrary.simpleMessage("Cuenta de Google"),
    "Gyawun": MessageLookupByLibrary.simpleMessage("Gyawun"),
    "Health_Reason_Download_Failed": MessageLookupByLibrary.simpleMessage(
      "La descarga falló.",
    ),
    "Health_Reason_Downloaded_File_Missing":
        MessageLookupByLibrary.simpleMessage("Falta el archivo descargado."),
    "Health_Reason_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Falta el archivo.",
    ),
    "Health_Reason_Local_File_Missing": MessageLookupByLibrary.simpleMessage(
      "Falta el archivo local.",
    ),
    "Hide_Lyrics": MessageLookupByLibrary.simpleMessage("Ocultar letras"),
    "High": MessageLookupByLibrary.simpleMessage("Alto"),
    "History": MessageLookupByLibrary.simpleMessage("Historial"),
    "Home": MessageLookupByLibrary.simpleMessage("Inicio"),
    "Import": MessageLookupByLibrary.simpleMessage("Importar"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "Importar lista de reproducción",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("En curso"),
    "Issues_Found": m13,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "Se encontró 1 problema.",
    ),
    "Jamendo_Client_Id_Help": MessageLookupByLibrary.simpleMessage(
      "Crea un ID de cliente gratis en devportal.jamendo.com y pégalo aquí.",
    ),
    "Jamendo_Client_Id_Title": MessageLookupByLibrary.simpleMessage(
      "ID de cliente de Jamendo",
    ),
    "Jamendo_Needs_Client_Id": MessageLookupByLibrary.simpleMessage(
      "Jamendo necesita un ID de cliente gratis. Créalo en devportal.jamendo.com y añádelo aquí.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Idioma"),
    "Library": MessageLookupByLibrary.simpleMessage("Biblioteca"),
    "Library_Health": MessageLookupByLibrary.simpleMessage(
      "Salud de la biblioteca",
    ),
    "Library_Healthy_Desc": MessageLookupByLibrary.simpleMessage(
      "No se encontraron archivos faltantes, descargas dañadas ni canciones duplicadas.",
    ),
    "Library_Healthy_Title": MessageLookupByLibrary.simpleMessage(
      "Tu biblioteca se ve bien.",
    ),
    "Link_Files": MessageLookupByLibrary.simpleMessage("Vincular archivos"),
    "Link_Matching_Files": MessageLookupByLibrary.simpleMessage(
      "¿Vincular los archivos correspondientes?",
    ),
    "Load_More": MessageLookupByLibrary.simpleMessage("Cargar más"),
    "Local_Files": MessageLookupByLibrary.simpleMessage("Archivos locales"),
    "Local_Folder_Refreshed": m14,
    "Loudness_And_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Volumen y ecualizador",
    ),
    "Loudness_Enhancer": MessageLookupByLibrary.simpleMessage(
      "Mejorador de volumen",
    ),
    "Low": MessageLookupByLibrary.simpleMessage("Bajo"),
    "Made_In_Kashmir": MessageLookupByLibrary.simpleMessage(
      "Hecho en Cachemira",
    ),
    "Matches_Count": m15,
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Migrar desde Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Importa favoritos, listas, historial, ajustes y registros de descargas de una copia de Gyawun",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini reproductor"),
    "Missing_Downloaded_Files_Message": m16,
    "Missing_Local_Files_Section": m17,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Se quitó la canción local faltante.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Se quitaron las canciones faltantes de la lista.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Más opciones"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Desde Gyawun"),
    "Music_From_Country": m18,
    "Music_From_Country_First": m19,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Mostrar música de tu país primero en Inicio",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Música de mi país primero",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Nombre"),
    "Next": MessageLookupByLibrary.simpleMessage("Siguiente"),
    "Next_Song": MessageLookupByLibrary.simpleMessage("Siguiente canción"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Siguiente"),
    "No": MessageLookupByLibrary.simpleMessage("No"),
    "No_Audio_Files_Found": MessageLookupByLibrary.simpleMessage(
      "No se encontraron archivos de audio en esta carpeta.",
    ),
    "No_File_Path": MessageLookupByLibrary.simpleMessage(
      "Sin ruta de archivo.",
    ),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "Sin conexión a Internet",
    ),
    "No_Lyrics": MessageLookupByLibrary.simpleMessage("Sin letras"),
    "No_Matches_In": m20,
    "No_Matches_With_Filters": m21,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "No se encontró ningún archivo descargado que coincida.",
    ),
    "No_New_Downloads_Already_Owned": m22,
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "No hay canciones sin conexión",
    ),
    "No_Online_Songs_Found": MessageLookupByLibrary.simpleMessage(
      "No se encontraron canciones para esta búsqueda.",
    ),
    "No_Radio_Stations": MessageLookupByLibrary.simpleMessage(
      "No se encontraron emisoras con estos filtros.",
    ),
    "No_Saved_Lyrics_Offline": MessageLookupByLibrary.simpleMessage(
      "Estás sin conexión. No hay letras guardadas para esta canción.",
    ),
    "No_Songs_Match": m23,
    "Not_Now": MessageLookupByLibrary.simpleMessage("Ahora no"),
    "Nothing_To_Show_Here": MessageLookupByLibrary.simpleMessage(
      "No hay nada que mostrar aquí.",
    ),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Reproduciendo ahora"),
    "Off": MessageLookupByLibrary.simpleMessage("Desactivado"),
    "On": MessageLookupByLibrary.simpleMessage("Activado"),
    "Opening_In_VLC": MessageLookupByLibrary.simpleMessage(
      "Abriendo en VLC...",
    ),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organización"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Otros resultados"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Más de 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pausa"),
    "Pause_Download": MessageLookupByLibrary.simpleMessage("Pausar descarga"),
    "Pay_With_UPI": MessageLookupByLibrary.simpleMessage("Pagar con UPI"),
    "Payment_Methods": MessageLookupByLibrary.simpleMessage("Métodos de pago"),
    "Personalised_Content": MessageLookupByLibrary.simpleMessage(
      "Contenido personalizado",
    ),
    "Play": MessageLookupByLibrary.simpleMessage("Reproducir"),
    "Play_All": MessageLookupByLibrary.simpleMessage("Reproducir todo"),
    "Play_All_Results": MessageLookupByLibrary.simpleMessage("Reproducir todo"),
    "Play_Downloads_First": MessageLookupByLibrary.simpleMessage(
      "Reproducir descargas primero",
    ),
    "Play_Downloads_First_Desc": MessageLookupByLibrary.simpleMessage(
      "Usa una copia descargada si existe. Ahorra datos móviles.",
    ),
    "Play_In_VLC": MessageLookupByLibrary.simpleMessage("Reproducir en VLC"),
    "Play_Next": MessageLookupByLibrary.simpleMessage("Reproducir siguiente"),
    "Playback": MessageLookupByLibrary.simpleMessage("Reproducción"),
    "Playback_And_Download": MessageLookupByLibrary.simpleMessage(
      "Reproducción y descarga",
    ),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historial de reproducción eliminado",
    ),
    "Playback_Search_History": MessageLookupByLibrary.simpleMessage(
      "Historial de reproducción y búsqueda",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Reproductor"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Lista"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Nombre de la lista"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Lista no disponible",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Listas de reproducción"),
    "Playlists_Missing_Songs_Section": m24,
    "Preview_30s": MessageLookupByLibrary.simpleMessage("Vista previa de 30 s"),
    "Previous": MessageLookupByLibrary.simpleMessage("Anterior"),
    "Previous_Song": MessageLookupByLibrary.simpleMessage("Canción anterior"),
    "Privacy": MessageLookupByLibrary.simpleMessage("Privacidad"),
    "Progress": MessageLookupByLibrary.simpleMessage("Progreso"),
    "Queued": MessageLookupByLibrary.simpleMessage("En cola"),
    "Queued_Count": m25,
    "Radio": MessageLookupByLibrary.simpleMessage("Radio"),
    "Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Búsquedas recientes",
    ),
    "Remote_Servers": MessageLookupByLibrary.simpleMessage(
      "Servidores remotos",
    ),
    "Remove": MessageLookupByLibrary.simpleMessage("Eliminar"),
    "Remove_All_History_Message": MessageLookupByLibrary.simpleMessage(
      "¿Estás seguro de que quieres borrar todo el historial?",
    ),
    "Remove_Broken_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "¿Quitar 1 descarga dañada?",
    ),
    "Remove_Broken_Downloads": MessageLookupByLibrary.simpleMessage(
      "Quitar descargas dañadas",
    ),
    "Remove_Broken_Downloads_Confirm": m26,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Quitar copia"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "¿Quitar 1 descarga duplicada?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m27,
    "Remove_From_Favourites": MessageLookupByLibrary.simpleMessage(
      "Eliminar de favoritos",
    ),
    "Remove_From_Library": MessageLookupByLibrary.simpleMessage(
      "Eliminar de la biblioteca",
    ),
    "Remove_From_YTMusic_Message": MessageLookupByLibrary.simpleMessage(
      "¿Estás seguro de que quieres eliminarlo de YTMusic?",
    ),
    "Remove_Message": MessageLookupByLibrary.simpleMessage(
      "¿Estás seguro de que quieres eliminarlo?",
    ),
    "Remove_Missing": MessageLookupByLibrary.simpleMessage("Quitar faltantes"),
    "Remove_Missing_From_Playlist": m28,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "¿Quitar esta canción local faltante de la caché?",
    ),
    "Remove_Missing_One_From_Playlist": m29,
    "Removed_Broken_Downloads": m30,
    "Removed_Duplicate_Downloads": m31,
    "Removed_One_Broken_Download": MessageLookupByLibrary.simpleMessage(
      "Se quitó 1 descarga dañada.",
    ),
    "Removed_One_Duplicate_Download": MessageLookupByLibrary.simpleMessage(
      "Se quitó 1 descarga duplicada.",
    ),
    "Rename": MessageLookupByLibrary.simpleMessage("Renombrar"),
    "Rename_Playlist": MessageLookupByLibrary.simpleMessage(
      "Renombrar lista de reproducción",
    ),
    "Rescan_Local_Folder": MessageLookupByLibrary.simpleMessage(
      "Volver a escanear carpeta local",
    ),
    "Reset_Visitor_Id": MessageLookupByLibrary.simpleMessage(
      "Restablecer ID de visitante",
    ),
    "Restore": MessageLookupByLibrary.simpleMessage("Restaurar"),
    "Restore_Backup_Subtitle": MessageLookupByLibrary.simpleMessage(
      "Restaurar una copia de Music Jester o Gyawun",
    ),
    "Restore_Confirm_Title": MessageLookupByLibrary.simpleMessage(
      "¿Restaurar esta copia de seguridad?",
    ),
    "Restore_Failed": MessageLookupByLibrary.simpleMessage(
      "No se pudieron restaurar los datos",
    ),
    "Restore_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restaurar canciones faltantes",
    ),
    "Restore_Success": MessageLookupByLibrary.simpleMessage(
      "Datos restaurados correctamente",
    ),
    "Restoring_Missing_Songs": MessageLookupByLibrary.simpleMessage(
      "Restaurando canciones faltantes...",
    ),
    "Resume_Download": MessageLookupByLibrary.simpleMessage(
      "Reanudar descarga",
    ),
    "Retry": MessageLookupByLibrary.simpleMessage("Reintentar"),
    "Retry_Failed_Downloads": m32,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Reintentar 1 descarga fallida",
    ),
    "Retrying_Failed_Downloads": m33,
    "Retrying_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Reintentando 1 descarga fallida.",
    ),
    "Rotate_Device": MessageLookupByLibrary.simpleMessage(
      "Gira el dispositivo para escribir.",
    ),
    "Save": MessageLookupByLibrary.simpleMessage("Guardar"),
    "Saved": MessageLookupByLibrary.simpleMessage("Guardado"),
    "Saved_Queues": MessageLookupByLibrary.simpleMessage("Colas guardadas"),
    "Saved_Queues_Desc": MessageLookupByLibrary.simpleMessage(
      "Continúa o elimina las colas de reproducción guardadas",
    ),
    "Scrobble_Played_Tracks": MessageLookupByLibrary.simpleMessage(
      "Registrar pistas reproducidas",
    ),
    "Search": MessageLookupByLibrary.simpleMessage("Buscar"),
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Busca en archivos locales, descargas, streaming y servidores remotos.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage("Buscar Gyawun"),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historial de búsqueda eliminado",
    ),
    "Search_Online_Hint": MessageLookupByLibrary.simpleMessage(
      "Busca canciones, artistas o géneros",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage(
      "Configuración de búsqueda",
    ),
    "Search_Songs": MessageLookupByLibrary.simpleMessage("Buscar canciones"),
    "Seconds_Count": m34,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Seleccionar color de acento",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage(
      "Seleccionar copia de seguridad",
    ),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Seleccionar icono de la lista",
    ),
    "Services": MessageLookupByLibrary.simpleMessage("Servicios"),
    "Settings": MessageLookupByLibrary.simpleMessage("Configuraciones"),
    "Share": MessageLookupByLibrary.simpleMessage("Compartir"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Mostrar menos"),
    "Show_Lyrics": MessageLookupByLibrary.simpleMessage("Mostrar letras"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Mostrar más"),
    "Show_Queue": MessageLookupByLibrary.simpleMessage("Mostrar cola"),
    "Shuffle": MessageLookupByLibrary.simpleMessage("Aleatorio"),
    "Skip": MessageLookupByLibrary.simpleMessage("Saltar"),
    "Skip_Silence": MessageLookupByLibrary.simpleMessage("Saltar silencio"),
    "Skipped_While_Offline": MessageLookupByLibrary.simpleMessage(
      "Omitido sin conexión.",
    ),
    "Sleep_Timer": MessageLookupByLibrary.simpleMessage(
      "Temporizador de apagado",
    ),
    "Song_History": MessageLookupByLibrary.simpleMessage(
      "Historial de canciones",
    ),
    "Songs": MessageLookupByLibrary.simpleMessage("Canciones"),
    "Songs_Count": m35,
    "Songs_Found": m36,
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Las canciones comenzarán a reproducirse pronto.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Código fuente"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Iniciar radio"),
    "Storage_Privacy": MessageLookupByLibrary.simpleMessage(
      "Almacenamiento y privacidad",
    ),
    "Streaming": MessageLookupByLibrary.simpleMessage("Streaming"),
    "Streaming_Quality": MessageLookupByLibrary.simpleMessage(
      "Calidad de transmisión",
    ),
    "Subscriptions": MessageLookupByLibrary.simpleMessage("Suscripciones"),
    "Support_Me_On_Kofi": MessageLookupByLibrary.simpleMessage(
      "Apóyame en Ko-fi",
    ),
    "Telegram": MessageLookupByLibrary.simpleMessage("Telegram"),
    "Theme_Dark_Mode": MessageLookupByLibrary.simpleMessage("Modo oscuro"),
    "Theme_Jester_Green": MessageLookupByLibrary.simpleMessage("Verde Jester"),
    "Theme_Light_Mode": MessageLookupByLibrary.simpleMessage("Modo claro"),
    "Theme_Midnight_Blue": MessageLookupByLibrary.simpleMessage(
      "Azul medianoche",
    ),
    "Theme_Mode": MessageLookupByLibrary.simpleMessage("Modo de tema"),
    "Theme_Rose_Pink": MessageLookupByLibrary.simpleMessage("Rosa"),
    "Theme_Royal_Violet": MessageLookupByLibrary.simpleMessage("Violeta real"),
    "Theme_Sunset_Orange": MessageLookupByLibrary.simpleMessage(
      "Naranja atardecer",
    ),
    "Theme_System_Default": MessageLookupByLibrary.simpleMessage(
      "Predeterminado del sistema",
    ),
    "Themes_Layout_Visual_Style": MessageLookupByLibrary.simpleMessage(
      "Temas, diseño y estilo visual",
    ),
    "Top_Results": MessageLookupByLibrary.simpleMessage("Mejores resultados"),
    "Track_Count": m37,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 pista"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage("Traducir letras"),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Activa una fuente para buscar.",
    ),
    "Turn_On_Source_Name": m38,
    "Under_3_Minutes": MessageLookupByLibrary.simpleMessage("Menos de 3 min"),
    "Unknown_Title": MessageLookupByLibrary.simpleMessage("Título desconocido"),
    "Update_Local_Song_List": MessageLookupByLibrary.simpleMessage(
      "Actualiza la lista de canciones locales.",
    ),
    "Version": MessageLookupByLibrary.simpleMessage("Versión"),
    "Videos": MessageLookupByLibrary.simpleMessage("Vídeos"),
    "View_Equalizer": MessageLookupByLibrary.simpleMessage(
      "Reproduce una canción para ver el ecualizador.",
    ),
    "Visitor_Id": MessageLookupByLibrary.simpleMessage("ID de visitante"),
    "Window_Effect": MessageLookupByLibrary.simpleMessage("Efecto de ventana"),
    "YTMusic": MessageLookupByLibrary.simpleMessage("YTMusic"),
    "Yes": MessageLookupByLibrary.simpleMessage("Sí"),
    "nSongs": m39,
  };
}
