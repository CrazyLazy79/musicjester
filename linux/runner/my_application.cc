#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#include <unistd.h>

// GtkStatusIcon is deprecated in GTK 3 but still available and works on
// X11 desktops without added libraries. Silence the warning-as-error.
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

static GtkWindow* main_window = nullptr;
static GtkStatusIcon* tray_icon = nullptr;
static gboolean quitting = FALSE;
static int saved_width = 1280;
static int saved_height = 720;
static int saved_x = G_MININT;
static int saved_y = G_MININT;
static gboolean saved_maximized = FALSE;
static gboolean mini_mode = FALSE;
static int normal_width = 1280;
static int normal_height = 720;
static int normal_x = G_MININT;
static int normal_y = G_MININT;
static gboolean normal_maximized = FALSE;
static GtkWidget* tray_mini_item = nullptr;
static FlMethodChannel* window_channel = nullptr;

static gchar* window_state_path() {
  return g_build_filename(g_get_user_config_dir(), "music-jester",
                          "window.ini", nullptr);
}

static void load_window_state() {
  g_autofree gchar* path = window_state_path();
  g_autoptr(GKeyFile) key_file = g_key_file_new();
  if (!g_key_file_load_from_file(key_file, path, G_KEY_FILE_NONE, nullptr)) {
    return;
  }
  g_autoptr(GError) error = nullptr;
  int width = g_key_file_get_integer(key_file, "window", "width", &error);
  if (error == nullptr && width > 200) saved_width = width;
  g_clear_error(&error);
  int height = g_key_file_get_integer(key_file, "window", "height", &error);
  if (error == nullptr && height > 200) saved_height = height;
  g_clear_error(&error);
  int x = g_key_file_get_integer(key_file, "window", "x", &error);
  if (error == nullptr) saved_x = x;
  g_clear_error(&error);
  int y = g_key_file_get_integer(key_file, "window", "y", &error);
  if (error == nullptr) saved_y = y;
  g_clear_error(&error);
  saved_maximized =
      g_key_file_get_boolean(key_file, "window", "maximized", nullptr);
}

static void save_window_state() {
  g_autofree gchar* path = window_state_path();
  g_autofree gchar* dir = g_path_get_dirname(path);
  g_mkdir_with_parents(dir, 0755);
  g_autoptr(GKeyFile) key_file = g_key_file_new();
  g_key_file_set_integer(key_file, "window", "width", saved_width);
  g_key_file_set_integer(key_file, "window", "height", saved_height);
  if (saved_x != G_MININT) {
    g_key_file_set_integer(key_file, "window", "x", saved_x);
  }
  if (saved_y != G_MININT) {
    g_key_file_set_integer(key_file, "window", "y", saved_y);
  }
  if (mini_mode) {
    g_key_file_set_integer(key_file, "window", "width", normal_width);
    g_key_file_set_integer(key_file, "window", "height", normal_height);
    if (normal_x != G_MININT) {
      g_key_file_set_integer(key_file, "window", "x", normal_x);
    }
    if (normal_y != G_MININT) {
      g_key_file_set_integer(key_file, "window", "y", normal_y);
    }
    g_key_file_set_boolean(key_file, "window", "maximized", normal_maximized);
  } else {
    if (main_window != nullptr) {
      saved_maximized = gtk_window_is_maximized(main_window);
    }
    g_key_file_set_boolean(key_file, "window", "maximized", saved_maximized);
  }
  g_key_file_save_to_file(key_file, path, nullptr);
}

static void mpris_call(const char* method) {
  g_autoptr(GDBusConnection) connection =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  if (connection == nullptr) return;
  g_autofree gchar* name = g_strdup_printf(
      "org.mpris.MediaPlayer2.app.musicjester.audio.instance%d", getpid());
  g_dbus_connection_call(connection, name, "/org/mpris/MediaPlayer2",
                         "org.mpris.MediaPlayer2.Player", method, nullptr,
                         nullptr, G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr,
                         nullptr);
}

static void tray_play_pause(GtkMenuItem* item, gpointer data) {
  mpris_call("PlayPause");
  gtk_status_icon_set_tooltip_text(tray_icon, "Music Jester");
}

static void tray_next(GtkMenuItem* item, gpointer data) { mpris_call("Next"); }

static void tray_previous(GtkMenuItem* item, gpointer data) {
  mpris_call("Previous");
}

static void tray_show(GtkMenuItem* item, gpointer data) {
  if (main_window == nullptr) return;
  gtk_widget_show(GTK_WIDGET(main_window));
  gtk_window_present(main_window);
}

static void tray_quit(GtkMenuItem* item, gpointer data) {
  if (main_window != nullptr) {
    // Use the normal close path so Flutter runs its exit handler and cleanup
    // before the application quits. This also works when the window is hidden.
    gtk_window_close(GTK_WINDOW(main_window));
    return;
  }
  g_application_quit(G_APPLICATION(data));
}

static gboolean tray_activate(GtkStatusIcon* icon, GdkEvent* event,
                              gpointer data) {
  if (main_window == nullptr) return FALSE;
  if (gtk_widget_get_visible(GTK_WIDGET(main_window))) {
    gtk_window_present(main_window);
  } else {
    gtk_widget_show(GTK_WIDGET(main_window));
    gtk_window_present(main_window);
  }
  return TRUE;
}

static void notify_mini_mode() {
  if (window_channel == nullptr) return;
  g_autoptr(FlValue) value = fl_value_new_bool(mini_mode);
  fl_method_channel_invoke_method(window_channel, "miniModeChanged", value,
                                  nullptr, nullptr, nullptr);
}

static void set_mini_mode(gboolean enable) {
  if (main_window == nullptr) return;
  GtkWindow* window = GTK_WINDOW(main_window);
  if (enable && !mini_mode) {
    normal_width = saved_width;
    normal_height = saved_height;
    normal_x = saved_x;
    normal_y = saved_y;
    normal_maximized = gtk_window_is_maximized(window);
    mini_mode = TRUE;
    if (normal_maximized) gtk_window_unmaximize(window);
    gtk_window_set_resizable(window, FALSE);
    gtk_window_set_default_size(window, 480, 180);
    gtk_window_resize(window, 480, 180);
    gtk_window_set_keep_above(window, TRUE);
  } else if (!enable && mini_mode) {
    mini_mode = FALSE;
    gtk_window_set_keep_above(window, FALSE);
    gtk_window_set_resizable(window, TRUE);
    gtk_window_set_default_size(window, normal_width, normal_height);
    gtk_window_resize(window, normal_width, normal_height);
    if (normal_x != G_MININT && normal_y != G_MININT) {
      gtk_window_move(window, normal_x, normal_y);
    }
    if (normal_maximized) gtk_window_maximize(window);
  } else {
    return;
  }
  if (tray_mini_item != nullptr) {
    gtk_menu_item_set_label(GTK_MENU_ITEM(tray_mini_item),
                            mini_mode ? "Exit mini player" : "Mini player");
  }
  notify_mini_mode();
}

static void tray_toggle_mini(GtkMenuItem* item, gpointer data) {
  set_mini_mode(!mini_mode);
}

static void window_method_call_cb(FlMethodChannel* channel,
                                  FlMethodCall* method_call,
                                  gpointer user_data) {
  const gchar* method = fl_method_call_get_name(method_call);
  if (g_strcmp0(method, "setMiniMode") == 0) {
    FlValue* args = fl_method_call_get_args(method_call);
    gboolean enable = args != nullptr &&
                      fl_value_get_type(args) == FL_VALUE_TYPE_BOOL &&
                      fl_value_get_bool(args);
    set_mini_mode(enable);
    g_autoptr(FlValue) result = fl_value_new_bool(mini_mode);
    fl_method_call_respond_success(method_call, result, nullptr);
  } else if (g_strcmp0(method, "getMiniMode") == 0) {
    g_autoptr(FlValue) result = fl_value_new_bool(mini_mode);
    fl_method_call_respond_success(method_call, result, nullptr);
  } else {
    fl_method_call_respond_not_implemented(method_call, nullptr);
  }
}

static void create_tray_icon(GApplication* application) {
  if (tray_icon != nullptr) return;
  g_autofree gchar* exe = g_file_read_link("/proc/self/exe", nullptr);
  if (exe != nullptr) {
    g_autofree gchar* dir = g_path_get_dirname(exe);
    g_autofree gchar* icon_path = g_build_filename(
        dir, "data", "flutter_assets", "assets", "images", "icon.png",
        nullptr);
    if (g_file_test(icon_path, G_FILE_TEST_EXISTS)) {
      tray_icon = gtk_status_icon_new_from_file(icon_path);
    }
  }
  if (tray_icon == nullptr) {
    tray_icon = gtk_status_icon_new_from_icon_name("music-jester");
  }
  if (tray_icon == nullptr) return;
  gtk_status_icon_set_tooltip_text(tray_icon, "Music Jester");
  gtk_status_icon_set_visible(tray_icon, TRUE);
  g_signal_connect(tray_icon, "activate", G_CALLBACK(tray_activate),
                   application);

  GtkWidget* menu = gtk_menu_new();
  GtkWidget* show = gtk_menu_item_new_with_label("Show Music Jester");
  GtkWidget* play = gtk_menu_item_new_with_label("Play / Pause");
  GtkWidget* next = gtk_menu_item_new_with_label("Next track");
  GtkWidget* previous = gtk_menu_item_new_with_label("Previous track");
  tray_mini_item = gtk_menu_item_new_with_label("Mini player");
  GtkWidget* quit = gtk_menu_item_new_with_label("Quit");
  g_signal_connect(show, "activate", G_CALLBACK(tray_show), nullptr);
  g_signal_connect(play, "activate", G_CALLBACK(tray_play_pause), nullptr);
  g_signal_connect(next, "activate", G_CALLBACK(tray_next), nullptr);
  g_signal_connect(previous, "activate", G_CALLBACK(tray_previous), nullptr);
  g_signal_connect(tray_mini_item, "activate", G_CALLBACK(tray_toggle_mini),
                   nullptr);
  g_signal_connect(quit, "activate", G_CALLBACK(tray_quit), application);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), show);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), play);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), next);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), previous);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), tray_mini_item);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), gtk_separator_menu_item_new());
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), quit);
  gtk_widget_show_all(menu);
  g_object_set_data_full(G_OBJECT(tray_icon), "menu", menu,
                         (GDestroyNotify)gtk_widget_destroy);
}

static gboolean on_window_configure(GtkWidget* widget,
                                    GdkEventConfigure* event,
                                    gpointer data) {
  if (mini_mode) return FALSE;
  if (event->width > 200 && event->height > 200) {
    saved_width = event->width;
    saved_height = event->height;
  }
  if (!gtk_window_is_maximized(GTK_WINDOW(widget))) {
    saved_x = event->x;
    saved_y = event->y;
  }
  return FALSE;
}

static gboolean on_window_delete(GtkWidget* widget, GdkEvent* event,
                                 gpointer data) {
  quitting = TRUE;
  save_window_state();
  return FALSE;
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

static void apply_saved_window_geometry(GtkWindow* window) {
  int width = saved_width;
  int height = saved_height;
  int x = saved_x;
  int y = saved_y;
  GdkDisplay* display = gdk_display_get_default();
  GdkMonitor* monitor = nullptr;
  if (display != nullptr) {
    monitor = gdk_display_get_primary_monitor(display);
    if (monitor == nullptr && gdk_display_get_n_monitors(display) > 0) {
      monitor = gdk_display_get_monitor(display, 0);
    }
  }
  if (monitor != nullptr) {
    GdkRectangle area;
    gdk_monitor_get_workarea(monitor, &area);
    if (area.width > 0 && area.height > 0) {
      int max_width = area.width > 320 ? area.width : 320;
      int max_height = area.height > 240 ? area.height : 240;
      width = CLAMP(width, 320, max_width);
      height = CLAMP(height, 240, max_height);
      gboolean fits = x != G_MININT && y != G_MININT &&
                      x >= area.x && y >= area.y &&
                      x + width <= area.x + area.width &&
                      y + height <= area.y + area.height;
      if (!fits) {
        x = area.x + (area.width - width) / 2;
        y = area.y + (area.height - height) / 2;
      }
    }
  }
  gtk_window_set_default_size(window, width, height);
  if (x != G_MININT && y != G_MININT) {
    gtk_window_move(window, x, y);
  }
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  if (main_window != nullptr) {
    gtk_widget_show(GTK_WIDGET(main_window));
    gtk_window_present(main_window);
    return;
  }

  MyApplication* self = MY_APPLICATION(application);
  load_window_state();

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  main_window = window;
  g_object_add_weak_pointer(G_OBJECT(window), (gpointer*)&main_window);
  apply_saved_window_geometry(window);
  if (saved_maximized) gtk_window_maximize(window);

  g_signal_connect(window, "configure-event", G_CALLBACK(on_window_configure),
                   nullptr);
  g_signal_connect(window, "delete-event", G_CALLBACK(on_window_delete),
                   nullptr);

  gtk_window_set_title(window, "Music Jester");

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  FlEngine* engine = fl_view_get_engine(view);
  FlBinaryMessenger* messenger = fl_engine_get_binary_messenger(engine);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  window_channel = fl_method_channel_new(
      messenger, "app.musicjester/window", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(window_channel,
                                            window_method_call_cb, nullptr,
                                            nullptr);

  create_tray_icon(application);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  save_window_state();
  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
