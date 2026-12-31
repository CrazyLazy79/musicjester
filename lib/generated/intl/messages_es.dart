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

  static String m0(count) => "Descargas dañadas (${count})";

  static String m1(country) => "${country} (automático)";

  static String m2(count) =>
      "${count} pistas descargadas se vincularon de nuevo.";

  static String m3(count) => "Canciones duplicadas (${count})";

  static String m4(count) =>
      "${count} pistas descargadas se encontraron en esa carpeta.";

  static String m5(count) => "Se encontraron ${count} problemas.";

  static String m6(count) => "Carpeta local actualizada. ${count} canciones.";

  static String m7(count) =>
      "${count} pistas descargadas no están en su carpeta anterior. Elige la carpeta donde están ahora los archivos o salta este paso y descárgalas más tarde.";

  static String m8(count) => "Archivos locales faltantes (${count})";

  static String m9(country) => "Música de ${country}";

  static String m10(country) =>
      "Mostrar música de ${country} primero en Inicio";

  static String m11(source) => "Sin resultados en ${source}.";

  static String m12(source) => "Sin resultados con estos filtros en ${source}.";

  static String m13(count) => "Listas con canciones faltantes (${count})";

  static String m14(count) => "En cola (${count})";

  static String m15(count) => "¿Quitar ${count} descargas dañadas?";

  static String m16(count) => "¿Quitar ${count} descargas duplicadas?";

  static String m17(count, playlist) =>
      "¿Quitar ${count} canciones faltantes de \"${playlist}\"?";

  static String m18(playlist) =>
      "¿Quitar 1 canción faltante de \"${playlist}\"?";

  static String m19(count) => "Se quitaron ${count} descargas dañadas.";

  static String m20(count) => "Se quitaron ${count} descargas duplicadas.";

  static String m21(count) => "Reintentar ${count} descargas fallidas";

  static String m22(count) => "Reintentando ${count} descargas fallidas.";

  static String m23(count) => "${count} segundos";

  static String m24(count) => "${count} pistas";

  static String m25(source) => "Activa ${source} para buscar.";

  static String m26(count) =>
      "${Intl.plural(count, zero: 'No hay canciones', one: '1 canción', other: '${count} canciones')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "About": MessageLookupByLibrary.simpleMessage("Acerca de"),
    "Accent_Color": MessageLookupByLibrary.simpleMessage("Color de acento"),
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
    "Amoled_Black": MessageLookupByLibrary.simpleMessage("Negro AMOLED"),
    "Any_Length": MessageLookupByLibrary.simpleMessage("Cualquier duración"),
    "App_Folder": MessageLookupByLibrary.simpleMessage(
      "Carpeta de la aplicación",
    ),
    "App_Theme": MessageLookupByLibrary.simpleMessage("Tema de la app"),
    "Appearance_Theme": MessageLookupByLibrary.simpleMessage("Tema"),
    "Appearence": MessageLookupByLibrary.simpleMessage("Apariencia"),
    "Artists": MessageLookupByLibrary.simpleMessage("Artistas"),
    "Audio_And_Playback": MessageLookupByLibrary.simpleMessage(
      "Audio y reproducción",
    ),
    "Autofetch_Songs": MessageLookupByLibrary.simpleMessage(
      "Reproducir canciones similares automáticamente",
    ),
    "Back": MessageLookupByLibrary.simpleMessage("Atrás"),
    "Backup": MessageLookupByLibrary.simpleMessage("Copia de seguridad"),
    "Backup_And_Restore": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad y restauración",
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
    "Backup_Success": MessageLookupByLibrary.simpleMessage(
      "Copia de seguridad creada correctamente en",
    ),
    "Battery_Optimisation_message": MessageLookupByLibrary.simpleMessage(
      "Haz clic aquí para desactivar la optimización de batería para que Gyawun funcione correctamente",
    ),
    "Battery_Optimisation_title": MessageLookupByLibrary.simpleMessage(
      "Optimización de batería detectada",
    ),
    "Broken_Downloads_Section": m0,
    "Bug_Report": MessageLookupByLibrary.simpleMessage("Reporte de errores"),
    "Buy_Me_A_Coffee": MessageLookupByLibrary.simpleMessage("Cómprame un café"),
    "Cancel": MessageLookupByLibrary.simpleMessage("Cancelar"),
    "Check_Again": MessageLookupByLibrary.simpleMessage("Comprobar de nuevo"),
    "Check_For_Update": MessageLookupByLibrary.simpleMessage(
      "Buscar actualizaciones",
    ),
    "Choose_App_Theme": MessageLookupByLibrary.simpleMessage(
      "Elegir tema de la app",
    ),
    "Choose_Country": MessageLookupByLibrary.simpleMessage("Elegir país"),
    "Choose_Folder": MessageLookupByLibrary.simpleMessage("Elegir carpeta"),
    "Choose_Local_Folder_First": MessageLookupByLibrary.simpleMessage(
      "Elige primero una carpeta de música local.",
    ),
    "Choose_Theme": MessageLookupByLibrary.simpleMessage("Elegir tema"),
    "Clear_Recent_Searches": MessageLookupByLibrary.simpleMessage(
      "Borrar búsquedas recientes",
    ),
    "Clear_Search": MessageLookupByLibrary.simpleMessage("Borrar búsqueda"),
    "Close": MessageLookupByLibrary.simpleMessage("Cerrar"),
    "Confirm": MessageLookupByLibrary.simpleMessage("Confirmar"),
    "Confirm_Delete_All_Message": MessageLookupByLibrary.simpleMessage(
      "¿Seguro que quieres eliminarlos?",
    ),
    "Content": MessageLookupByLibrary.simpleMessage("Contenido"),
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
    "Country": MessageLookupByLibrary.simpleMessage("País"),
    "Country_Automatic": m1,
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
    "Download_Started": MessageLookupByLibrary.simpleMessage(
      "Descarga iniciada...",
    ),
    "Downloaded": MessageLookupByLibrary.simpleMessage("Descargado"),
    "Downloaded_Tracks_Linked_Again": m2,
    "Downloading": MessageLookupByLibrary.simpleMessage("Descargando"),
    "Downloads": MessageLookupByLibrary.simpleMessage("Descargas"),
    "Duplicate_Songs_Section": m3,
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
    "Found_Downloaded_Files_Message": m4,
    "From_3_To_10_Minutes": MessageLookupByLibrary.simpleMessage("3-10 min"),
    "Gapless_Playback": MessageLookupByLibrary.simpleMessage(
      "Reproducción sin pausas",
    ),
    "Gapless_Playback_Desc": MessageLookupByLibrary.simpleMessage(
      "Sin pausa entre canciones. Se aplica tras reiniciar.",
    ),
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
    "High": MessageLookupByLibrary.simpleMessage("Alto"),
    "History": MessageLookupByLibrary.simpleMessage("Historial"),
    "Home": MessageLookupByLibrary.simpleMessage("Inicio"),
    "Import": MessageLookupByLibrary.simpleMessage("Importar"),
    "Import_Playlist": MessageLookupByLibrary.simpleMessage(
      "Importar lista de reproducción",
    ),
    "In_Progress": MessageLookupByLibrary.simpleMessage("En curso"),
    "Issues_Found": m5,
    "Issues_Found_One": MessageLookupByLibrary.simpleMessage(
      "Se encontró 1 problema.",
    ),
    "Jhelum_Corp": MessageLookupByLibrary.simpleMessage("Jhelum Corp"),
    "Language": MessageLookupByLibrary.simpleMessage("Idioma"),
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
    "Local_Files": MessageLookupByLibrary.simpleMessage("Archivos locales"),
    "Local_Folder_Refreshed": m6,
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
    "Migrate_From_Gyawun": MessageLookupByLibrary.simpleMessage(
      "Migrar desde Gyawun",
    ),
    "Migrate_From_Gyawun_Desc": MessageLookupByLibrary.simpleMessage(
      "Importa favoritos, listas, historial, ajustes y registros de descargas de una copia de Gyawun",
    ),
    "Mini_Player": MessageLookupByLibrary.simpleMessage("Mini reproductor"),
    "Missing_Downloaded_Files_Message": m7,
    "Missing_Local_Files_Section": m8,
    "Missing_Local_Removed": MessageLookupByLibrary.simpleMessage(
      "Se quitó la canción local faltante.",
    ),
    "Missing_Songs_Removed_From_Playlist": MessageLookupByLibrary.simpleMessage(
      "Se quitaron las canciones faltantes de la lista.",
    ),
    "More_Options": MessageLookupByLibrary.simpleMessage("Más opciones"),
    "Move_From_Gyawun": MessageLookupByLibrary.simpleMessage("Desde Gyawun"),
    "Music_From_Country": m9,
    "Music_From_Country_First": m10,
    "Music_From_Country_First_Generic": MessageLookupByLibrary.simpleMessage(
      "Mostrar música de tu país primero en Inicio",
    ),
    "Music_From_My_Country_First": MessageLookupByLibrary.simpleMessage(
      "Música de mi país primero",
    ),
    "Name": MessageLookupByLibrary.simpleMessage("Nombre"),
    "Next": MessageLookupByLibrary.simpleMessage("Siguiente"),
    "Next_Up": MessageLookupByLibrary.simpleMessage("Siguiente"),
    "No": MessageLookupByLibrary.simpleMessage("No"),
    "No_File_Path": MessageLookupByLibrary.simpleMessage(
      "Sin ruta de archivo.",
    ),
    "No_Internet_Connection": MessageLookupByLibrary.simpleMessage(
      "Sin conexión a Internet",
    ),
    "No_Matches_In": m11,
    "No_Matches_With_Filters": m12,
    "No_Matching_Downloads": MessageLookupByLibrary.simpleMessage(
      "No se encontró ningún archivo descargado que coincida.",
    ),
    "No_Offline_Songs": MessageLookupByLibrary.simpleMessage(
      "No hay canciones sin conexión",
    ),
    "Not_Now": MessageLookupByLibrary.simpleMessage("Ahora no"),
    "Now_Playing": MessageLookupByLibrary.simpleMessage("Reproduciendo ahora"),
    "Off": MessageLookupByLibrary.simpleMessage("Desactivado"),
    "On": MessageLookupByLibrary.simpleMessage("Activado"),
    "Organisation": MessageLookupByLibrary.simpleMessage("Organización"),
    "Other_Results": MessageLookupByLibrary.simpleMessage("Otros resultados"),
    "Over_10_Minutes": MessageLookupByLibrary.simpleMessage("Más de 10 min"),
    "Pause": MessageLookupByLibrary.simpleMessage("Pausa"),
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
    "Play_Next": MessageLookupByLibrary.simpleMessage("Reproducir siguiente"),
    "Playback_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historial de reproducción eliminado",
    ),
    "Player_Title": MessageLookupByLibrary.simpleMessage("Reproductor"),
    "Playlist_Fallback": MessageLookupByLibrary.simpleMessage("Lista"),
    "Playlist_Name": MessageLookupByLibrary.simpleMessage("Nombre de la lista"),
    "Playlist_Not_Available": MessageLookupByLibrary.simpleMessage(
      "Lista no disponible",
    ),
    "Playlists": MessageLookupByLibrary.simpleMessage("Listas de reproducción"),
    "Playlists_Missing_Songs_Section": m13,
    "Previous": MessageLookupByLibrary.simpleMessage("Anterior"),
    "Progress": MessageLookupByLibrary.simpleMessage("Progreso"),
    "Queued": MessageLookupByLibrary.simpleMessage("En cola"),
    "Queued_Count": m14,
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
    "Remove_Broken_Downloads_Confirm": m15,
    "Remove_Copy": MessageLookupByLibrary.simpleMessage("Quitar copia"),
    "Remove_Duplicate_Download_Confirm": MessageLookupByLibrary.simpleMessage(
      "¿Quitar 1 descarga duplicada?",
    ),
    "Remove_Duplicate_Downloads_Confirm": m16,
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
    "Remove_Missing_From_Playlist": m17,
    "Remove_Missing_Local_Confirm": MessageLookupByLibrary.simpleMessage(
      "¿Quitar esta canción local faltante de la caché?",
    ),
    "Remove_Missing_One_From_Playlist": m18,
    "Removed_Broken_Downloads": m19,
    "Removed_Duplicate_Downloads": m20,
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
    "Retry_Failed_Downloads": m21,
    "Retry_One_Failed_Download": MessageLookupByLibrary.simpleMessage(
      "Reintentar 1 descarga fallida",
    ),
    "Retrying_Failed_Downloads": m22,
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
    "Search_Empty_Hint": MessageLookupByLibrary.simpleMessage(
      "Busca en archivos locales, descargas, streaming y servidores remotos.",
    ),
    "Search_Gyawun": MessageLookupByLibrary.simpleMessage("Buscar Gyawun"),
    "Search_History_Deleted": MessageLookupByLibrary.simpleMessage(
      "Historial de búsqueda eliminado",
    ),
    "Search_Settings": MessageLookupByLibrary.simpleMessage(
      "Configuración de búsqueda",
    ),
    "Seconds_Count": m23,
    "Select_Accent_Color": MessageLookupByLibrary.simpleMessage(
      "Seleccionar color de acento",
    ),
    "Select_Backup": MessageLookupByLibrary.simpleMessage(
      "Seleccionar copia de seguridad",
    ),
    "Select_Playlist_Icon": MessageLookupByLibrary.simpleMessage(
      "Seleccionar icono de la lista",
    ),
    "Settings": MessageLookupByLibrary.simpleMessage("Configuraciones"),
    "Share": MessageLookupByLibrary.simpleMessage("Compartir"),
    "Sheikh_Haziq": MessageLookupByLibrary.simpleMessage("Sheikh Haziq"),
    "Show_Less": MessageLookupByLibrary.simpleMessage("Mostrar menos"),
    "Show_More": MessageLookupByLibrary.simpleMessage("Mostrar más"),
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
    "Songs_Will_Start_Playing_Soon": MessageLookupByLibrary.simpleMessage(
      "Las canciones comenzarán a reproducirse pronto.",
    ),
    "Source_Code": MessageLookupByLibrary.simpleMessage("Código fuente"),
    "Start_Radio": MessageLookupByLibrary.simpleMessage("Iniciar radio"),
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
    "Top_Results": MessageLookupByLibrary.simpleMessage("Mejores resultados"),
    "Track_Count": m24,
    "Track_Count_One": MessageLookupByLibrary.simpleMessage("1 pista"),
    "Translate_Lyrics": MessageLookupByLibrary.simpleMessage("Traducir letras"),
    "Turn_On_Source": MessageLookupByLibrary.simpleMessage(
      "Activa una fuente para buscar.",
    ),
    "Turn_On_Source_Name": m25,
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
    "nSongs": m26,
  };
}
