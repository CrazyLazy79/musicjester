import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/lastfm_service.dart';
import '../../../services/settings_manager.dart';

class LastFmPage extends StatefulWidget {
  const LastFmPage({super.key});

  @override
  State<LastFmPage> createState() => _LastFmPageState();
}

class _LastFmPageState extends State<LastFmPage> {
  final _apiKeyController = TextEditingController();
  final _apiSecretController = TextEditingController();
  final _service = GetIt.I<LastFmService>();
  String? _token;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final settings = GetIt.I<SettingsManager>();
    _apiKeyController.text = settings.lastFmApiKey ?? '';
    _apiSecretController.text = settings.lastFmApiSecret ?? '';
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiSecretController.dispose();
    super.dispose();
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openUrl(String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) _show('Could not open $url');
    } catch (_) {
      _show('Could not open $url');
    }
  }

  void _saveKeys() {
    final apiKey = _apiKeyController.text.trim();
    final apiSecret = _apiSecretController.text.trim();
    if (apiKey.isEmpty || apiSecret.isEmpty) {
      _show('Enter both the API key and API secret.');
      return;
    }

    GetIt.I<SettingsManager>().setLastFmApiKeys(
      apiKey: apiKey,
      apiSecret: apiSecret,
    );
    _token = null;
    _show('Last.fm API keys saved.');
  }

  Future<void> _connect() async {
    if (!_service.isConfigured) {
      _show('Save your API key and secret first.');
      return;
    }
    setState(() {
      _busy = true;
      _token = null;
    });
    try {
      final token = await _service.getToken();
      if (!mounted) return;
      _token = token;
      final opened = await launchUrl(
        _service.getAuthUri(token),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        _show('Could not open the Last.fm login page.');
        return;
      }
      _show('Approve Music Jester in Last.fm, then select Finish connection.');
    } catch (e) {
      _show('Could not start Last.fm login: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    if (!_service.isConfigured) {
      _show('Save your API key and secret first.');
      return;
    }
    final token = _token;
    if (token == null || token.isEmpty) {
      _show('Open Last.fm login first.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _service.createSession(token);
      _token = null;
      final username = GetIt.I<SettingsManager>().lastFmUsername;
      _show('Connected to Last.fm as ${username ?? 'your account'}.');
    } catch (e) {
      _show('Could not finish Last.fm login: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    setState(() => _busy = true);
    await _service.disconnect();
    _token = null;
    if (mounted) setState(() => _busy = false);
    _show('Disconnected from Last.fm.');
  }

  Future<void> _retryPending() async {
    setState(() => _busy = true);
    await _service.retryPending();
    if (mounted) setState(() => _busy = false);
    _show(
      _service.pendingCount.value == 0
          ? 'All saved scrobbles are sent.'
          : 'Still offline. Saved scrobbles will be sent later.',
    );
  }

  Future<void> _clearPending() async {
    await _service.clearPending();
    _show('Saved scrobbles cleared.');
  }

  Future<void> _removeOldestPending() async {
    await _service.removeOldestPending();
    _show('Oldest saved scrobble removed.');
  }

  String _oldestPendingLabel() {
    final timestamp = _service.oldestPendingTimestamp;
    if (timestamp == null) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(
      timestamp * 1000,
    ).toLocal();
    final text =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    final age = DateTime.now().difference(date);
    final relative = age.inDays > 0
        ? '${age.inDays} days old'
        : age.inHours > 0
        ? '${age.inHours} hours old'
        : '${age.inMinutes} minutes old';
    return 'Oldest saved scrobble: $relative ($text)';
  }

  @override
  Widget build(BuildContext context) {
    final settings = GetIt.I<SettingsManager>();
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([settings, _service.pendingCount]),
      builder: (context, _) {
        final connected = _service.isConnected;
        return Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                const ExpressiveAppBar(title: 'Last.fm', hasLeading: true),
              ];
            },
            body: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 800),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Scrobble the tracks you play to Last.fm. This is optional.',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    if (connected)
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          title: Text(
                            'Connected as '
                            '${settings.lastFmUsername ?? 'Last.fm user'}',
                          ),
                          subtitle: const Text(
                            'Tracks are scrobbled after you play about half '
                            'of the song.',
                          ),
                          trailing: TextButton(
                            onPressed: _busy ? null : _disconnect,
                            child: const Text('Disconnect'),
                          ),
                        ),
                      )
                    else ...[
                      Text('API keys', style: textTheme.titleMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _apiKeyController,
                        decoration: const InputDecoration(
                          labelText: 'API key',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _apiSecretController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'API secret',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _busy ? null : _saveKeys,
                        child: const Text('Save API keys'),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Connect your account',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        onPressed: _busy ? null : _connect,
                        child: const Text('Open Last.fm login'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'After you approve access, return to Music Jester and '
                        'select Finish connection.',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _busy ? null : _finish,
                        child: const Text('Finish connection'),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'You need your own Last.fm API key and secret. Music '
                        'Jester does not ship with shared keys. Create them at:',
                        style: textTheme.bodySmall,
                      ),
                      TextButton(
                        onPressed: () =>
                            _openUrl('https://www.last.fm/api/account/create'),
                        child: const Text(
                          'last.fm/api/account/create',
                          style: TextStyle(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                    if (_service.pendingCount.value > 0) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_service.pendingCount.value} scrobbles '
                                'are waiting to upload.',
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                connected
                                    ? 'They are saved on this device and will be '
                                          'sent when Last.fm is reachable.'
                                    : 'Connect Last.fm to upload them.',
                                style: textTheme.bodySmall,
                              ),
                              if (_service.oldestPendingTimestamp != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _oldestPendingLabel(),
                                  style: textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (connected)
                                    FilledButton.tonal(
                                      onPressed: _busy
                                          ? null
                                          : _retryPending,
                                      child: const Text('Send now'),
                                    ),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : _removeOldestPending,
                                    child: const Text('Remove oldest'),
                                  ),
                                  TextButton(
                                    onPressed: _busy ? null : _clearPending,
                                    child: const Text('Clear saved scrobbles'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
