import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../core/auth/auth_service.dart';
import '../../core/services/location_service.dart';
import '../../shared/widgets.dart';

/// Routes for the delivery-location flow. Exported into the app router so
/// the flow's screens live in this module, not in the router file.
List<GoRoute> locationRoutes(AppState appState) => [
  GoRoute(
    path: '/location',
    builder: (context, state) => LocationPermissionScreen(appState: appState),
  ),
  GoRoute(
    path: '/location-detect',
    builder: (context, state) => LocationDetectScreen(appState: appState),
  ),
  GoRoute(
    path: '/location-search',
    builder: (context, state) => LocationSearchScreen(appState: appState),
  ),
  GoRoute(
    path: '/addresses',
    builder: (context, state) => AddressesScreen(appState: appState),
  ),
  GoRoute(
    path: '/unavailable',
    builder: (context, state) => ServiceIssueScreen(
      appState: appState,
      inactive:
          (state.uri.queryParameters['mode'] ?? '') == 'inactive',
      pinCode: state.uri.queryParameters['pin'] ?? '',
      title: state.uri.queryParameters['title'] ?? '',
      subtitle: state.uri.queryParameters['subtitle'] ?? '',
      lat: double.tryParse(state.uri.queryParameters['lat'] ?? ''),
      lng: double.tryParse(state.uri.queryParameters['lng'] ?? ''),
    ),
  ),
];

/// Resolves a picked location against the backend serviceability check and
/// routes to the matching outcome. This is the ONLY way a location becomes
/// "active" in the app — the verdict always comes from
/// `check_serviceability` in Supabase, never from Flutter.
Future<void> resolveAndApplyLocation(
  BuildContext context,
  AppState appState, {
  required String pinCode,
  required String title,
  String subtitle = '',
  double? lat,
  double? lng,
  String? addressId,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final overlay = OverlayEntry(
    builder: (_) => const ColoredBox(
      color: Color(0xB30B1412),
      child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(overlay);
  final ServiceabilityResult result;
  try {
    result = await LocationService.checkServiceability(
      pinCode: pinCode,
      lat: lat,
      lng: lng,
    );
  } catch (error) {
    overlay.remove();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: const Text(
            'Could not reach VIPsMart to verify your area. Check your '
            'connection and try again.',
          ),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => resolveAndApplyLocation(
              context,
              appState,
              pinCode: pinCode,
              title: title,
              subtitle: subtitle,
              lat: lat,
              lng: lng,
              addressId: addressId,
            ),
          ),
        ),
      );
    return;
  }
  overlay.remove();
  if (!context.mounted) return;

  switch (result.state) {
    case ServiceabilityState.available:
      await appState.setDeliveryLocation(
        pinCode: pinCode,
        title: title,
        subtitle: subtitle,
        lat: lat,
        lng: lng,
        addressId: addressId,
        state: ServiceabilityState.available,
        location: result.location,
      );
      if (context.mounted) context.go('/app/home');
    case ServiceabilityState.inactive:
      await appState.setDeliveryLocation(
        pinCode: pinCode,
        title: title,
        subtitle: subtitle,
        lat: lat,
        lng: lng,
        addressId: addressId,
        state: ServiceabilityState.inactive,
        location: result.location,
      );
      if (context.mounted) {
        context.go(
          '/unavailable?mode=inactive'
          '&pin=${Uri.encodeComponent(pinCode)}'
          '&title=${Uri.encodeComponent(title)}'
          '&subtitle=${Uri.encodeComponent(subtitle)}',
        );
      }
    case ServiceabilityState.unavailable:
      if (context.mounted) {
        context.go(
          '/unavailable'
          '?pin=${Uri.encodeComponent(pinCode)}'
          '&title=${Uri.encodeComponent(title)}'
          '&subtitle=${Uri.encodeComponent(subtitle)}'
          '${lat != null ? '&lat=$lat' : ''}'
          '${lng != null ? '&lng=$lng' : ''}',
        );
      }
  }
}

String? _validateIndianPin(String? value) {
  final pin = (value ?? '').trim();
  if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin)) {
    return 'Enter a valid 6-digit PIN code';
  }
  return null;
}

// ---------------------------------------------------------------------------
// 1. Location permission introduction
// ---------------------------------------------------------------------------
class LocationPermissionScreen extends StatelessWidget {
  const LocationPermissionScreen({required this.appState, super.key});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: SingleChildScrollView(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go('/location-search'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Set location manually'),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.mint,
                        AppColors.mint.withValues(alpha: .2),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    size: 52,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                'Where should we deliver?',
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'VIPsMart delivers from shops in your neighbourhood. We use '
                'your location to show you the shops, products and delivery '
                'times that actually apply to your area — nothing else.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 26),
              _LocationPerk(
                icon: Icons.storefront_rounded,
                title: 'Only shops that serve you',
                body: 'Browse live menus and stock from verified local shops.',
              ),
              _LocationPerk(
                icon: Icons.timer_rounded,
                title: 'Accurate delivery times',
                body: 'Real ETAs and delivery charges for your exact area.',
              ),
              _LocationPerk(
                icon: Icons.lock_rounded,
                title: 'Your location stays private',
                body: 'Used only to find delivery areas — never sold or '
                    'shared.',
              ),
              const SizedBox(height: 26),
              PrimaryButton(
                label: 'Use my current location',
                icon: Icons.my_location_rounded,
                onPressed: () async {
                  // Pre-warm the permission prompt here so the next screen
                  // can detect the position directly.
                  await Geolocator.requestPermission();
                  if (context.mounted) context.go('/location-detect');
                },
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/location-search'),
                child: const Text(
                  'I’ll choose my area manually',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationPerk extends StatelessWidget {
  const _LocationPerk({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.mint,
            ),
            child: Icon(icon, size: 20, color: AppColors.success),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Current location detection
// ---------------------------------------------------------------------------
class LocationDetectScreen extends StatefulWidget {
  const LocationDetectScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<LocationDetectScreen> createState() => _LocationDetectScreenState();
}

class _LocationDetectScreenState extends State<LocationDetectScreen> {
  bool _busy = true;
  String? _error;
  bool _permissionForeverDenied = false;
  bool _gpsOff = false;
  Position? _position;
  Placemark? _placemark;

  @override
  void initState() {
    super.initState();
    _detect();
  }

  Future<void> _detect() async {
    setState(() {
      _busy = true;
      _error = null;
      _permissionForeverDenied = false;
      _gpsOff = false;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _busy = false;
          _gpsOff = true;
          _error = 'Location services are turned off on this device.';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        setState(() {
          _busy = false;
          _error = 'Location permission was not granted.';
        });
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _busy = false;
          _permissionForeverDenied = true;
          _error = 'VIPsMart was blocked from using your location.';
        });
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      List<Placemark> placemarks = [];
      try {
        placemarks = await Geocoding()
            .placemarkFromCoordinates(position.latitude, position.longitude);
      } catch (_) {
        // Reverse geocoding can fail offline; coordinates still work.
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _position = position;
        _placemark = placemarks.isNotEmpty ? placemarks.first : null;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Taking too long to find you. Try again or pick your area '
            'manually.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not detect your location. Try again or pick your '
            'area manually.';
      });
    }
  }

  String get _detectedAddress {
    final p = _placemark;
    if (p == null) return 'Lat ${_position?.latitude.toStringAsFixed(4)}, '
        'Lng ${_position?.longitude.toStringAsFixed(4)}';
    return [
      p.subLocality,
      p.locality,
      p.subAdministrativeArea,
      p.administrativeArea,
      p.postalCode,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
  }

  String get _detectedPin {
    final pin = _placemark?.postalCode?.trim() ?? '';
    return RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin) ? pin : '';
  }

  Future<void> _confirm() async {
    final pin = _detectedPin;
    if (pin.isEmpty) {
      // No reliable PIN from GPS — let the customer confirm it manually.
      if (context.mounted) context.go('/location-search');
      return;
    }
    await resolveAndApplyLocation(
      context,
      widget.appState,
      pinCode: pin,
      title: _placemark?.locality?.trim().isNotEmpty == true
          ? _placemark!.locality!.trim()
          : 'Current location',
      subtitle: _detectedAddress,
      lat: _position?.latitude,
      lng: _position?.longitude,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Detecting your location'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: AppColors.success),
                      const SizedBox(height: 22),
                      Text(
                        'Finding you…',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Make sure GPS is on and you have a clear view of the '
                        'sky.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                )
              else ...[
                Icon(
                  _error == null
                      ? Icons.location_on_rounded
                      : _permissionForeverDenied
                          ? Icons.block_rounded
                          : _gpsOff
                              ? Icons.gps_off_rounded
                              : Icons.error_outline_rounded,
                  size: 52,
                  color: _error == null
                      ? AppColors.success
                      : AppColors.warning,
                ),
                const SizedBox(height: 18),
                Text(
                  _error ?? 'We found you',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_error == null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _detectedAddress,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                  if (_detectedPin.isEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'We couldn’t read your PIN code from GPS — confirm it '
                      'on the next screen.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 10),
                  if (_permissionForeverDenied)
                    TextButton.icon(
                      onPressed: Geolocator.openAppSettings,
                      icon: const Icon(Icons.settings_rounded, size: 18),
                      label: const Text('Open device settings'),
                    ),
                  if (_gpsOff)
                    TextButton.icon(
                      onPressed: Geolocator.openLocationSettings,
                      icon: const Icon(Icons.settings_rounded, size: 18),
                      label: const Text('Turn on location services'),
                    ),
                ],
                const Spacer(),
                PrimaryButton(
                  label: _error == null
                      ? 'Deliver here'
                      : 'Try again',
                  onPressed: _error == null ? _confirm : _detect,
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => context.go('/location-search'),
                  child: const Text(
                    'Set location manually',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Manual selection — PIN code entry and address search
// ---------------------------------------------------------------------------
class LocationSearchScreen extends StatefulWidget {
  const LocationSearchScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final _pinController = TextEditingController();
  final _searchController = TextEditingController();
  final _pinFormKey = GlobalKey<FormState>();
  bool _checkingPin = false;
  List<String> _searchResults = [];
  bool _searching = false;

  @override
  void dispose() {
    _pinController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _usePin() async {
    if (!_pinFormKey.currentState!.validate()) return;
    setState(() => _checkingPin = true);
    await resolveAndApplyLocation(
      context,
      widget.appState,
      pinCode: _pinController.text.trim(),
      title: 'PIN ${_pinController.text.trim()}',
    );
    if (mounted) setState(() => _checkingPin = false);
  }

  Future<void> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await Geocoding().locationFromAddress(
        '$trimmed, India',
      );
      final names = <String>[];
      for (final location in results.take(5)) {
        String label = trimmed;
        try {
          final placemarks = await Geocoding().placemarkFromCoordinates(
            location.latitude,
            location.longitude,
          );
          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            label = [
              p.subLocality,
              p.locality,
              p.administrativeArea,
              p.postalCode,
            ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
          }
        } catch (_) {
          // Keep the raw query as the label.
        }
        names.add(label);
        // Stash coordinates for the confirm step.
        _resultCoordinates[label] = (
          lat: location.latitude,
          lng: location.longitude,
        );
      }
      if (mounted) setState(() => _searchResults = names);
    } catch (_) {
      if (mounted) {
        setState(() => _searchResults = []);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Search is unavailable right now — try a PIN '
                  'code instead.'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  final Map<String, ({double lat, double lng})> _resultCoordinates = {};

  Future<void> _pickResult(String label) async {
    final coords = _resultCoordinates[label];
    final pinMatch = RegExp(r'\b[1-9][0-9]{5}\b').firstMatch(label);
    await resolveAndApplyLocation(
      context,
      widget.appState,
      pinCode: pinMatch?.group(0) ?? '',
      title: label.split(',').first.trim(),
      subtitle: label,
      lat: coords?.lat,
      lng: coords?.lng,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Set your delivery area'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          children: [
            Text(
              'Search your area',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Area, city or landmark',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.success,
                          ),
                        ),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onSubmitted: _search,
              onChanged: (value) {
                if (value.trim().length >= 3) _search(value);
              },
            ),
            if (_searchResults.isNotEmpty) ...[
              const SizedBox(height: 10),
              ..._searchResults.map(
                (label) => Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.line),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.place_rounded,
                        color: AppColors.success),
                    title: Text(label, style: const TextStyle(fontSize: 14)),
                    onTap: () => _pickResult(label),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(child: Divider(color: AppColors.line)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR',
                    style: text.labelSmall?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: AppColors.line)),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              'Enter your PIN code',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Form(
              key: _pinFormKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.4,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '560038',
                        prefixIcon: const Icon(Icons.pin_drop_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      validator: _validateIndianPin,
                      onFieldSubmitted: (_) => _usePin(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 58,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _checkingPin ? null : _usePin,
                      child: _checkingPin
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Check'),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.appState.isAuthenticated &&
                widget.appState.userUid != null) ...[
              const SizedBox(height: 26),
              _SavedAddressesPreview(appState: widget.appState),
            ],
          ],
        ),
      ),
    );
  }
}

class _SavedAddressesPreview extends StatefulWidget {
  const _SavedAddressesPreview({required this.appState});

  final AppState appState;

  @override
  State<_SavedAddressesPreview> createState() => _SavedAddressesPreviewState();
}

class _SavedAddressesPreviewState extends State<_SavedAddressesPreview> {
  List<CustomerAddress>? _addresses;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = widget.appState.userUid;
    if (uid == null || !AuthService.available) return;
    try {
      final addresses = await LocationService.fetchAddresses(uid);
      if (mounted) setState(() => _addresses = addresses);
    } catch (_) {
      // Saved addresses are a convenience — the manual flow still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    final addresses = _addresses;
    if (addresses == null || addresses.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Saved addresses',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...addresses.map(
          (address) => Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.line),
            ),
            child: ListTile(
              leading: const Icon(Icons.home_rounded, color: AppColors.success),
              title: Text(address.label,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                [address.shortLine, address.pinCode]
                    .where((part) => part.isNotEmpty)
                    .join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => resolveAndApplyLocation(
                context,
                widget.appState,
                pinCode: address.pinCode,
                title: address.label,
                subtitle: address.shortLine,
                lat: address.lat,
                lng: address.lng,
                addressId: address.id,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Saved address management
// ---------------------------------------------------------------------------
class AddressesScreen extends StatefulWidget {
  const AddressesScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  List<CustomerAddress>? _addresses;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = widget.appState.userUid;
    if (uid == null || !AuthService.available) {
      setState(() => _loading = false);
      return;
    }
    try {
      final addresses = await LocationService.fetchAddresses(uid);
      if (mounted) setState(() {
        _addresses = addresses;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditor([CustomerAddress? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddressEditorSheet(
        appState: widget.appState,
        existing: existing,
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _useAddress(CustomerAddress address) async {
    await resolveAndApplyLocation(
      context,
      widget.appState,
      pinCode: address.pinCode,
      title: address.label,
      subtitle: address.shortLine,
      lat: address.lat,
      lng: address.lng,
      addressId: address.id,
    );
  }

  Future<void> _delete(CustomerAddress address) async {
    try {
      await LocationService.deleteAddress(address.id);
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Could not delete the address. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final addresses = _addresses ?? const [];
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Saved addresses'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        onPressed: _openEditor,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add address'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.success))
            : addresses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bookmark_border_rounded,
                            size: 46, color: AppColors.muted),
                        const SizedBox(height: 12),
                        Text(
                          'No saved addresses yet',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Save a delivery address to check out faster next '
                          'time.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    itemCount: addresses.length,
                    itemBuilder: (context, index) {
                      final address = addresses[index];
                      final active =
                          widget.appState.deliveryLocation?.addressId ==
                              address.id;
                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: active ? AppColors.success : AppColors.line,
                            width: active ? 1.6 : 1,
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            active
                                ? Icons.check_circle_rounded
                                : Icons.home_rounded,
                            color: active
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                          title: Row(
                            children: [
                              Text(
                                address.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (address.isDefault) ...[
                                const SizedBox(width: 8),
                                const StatusPill('Default', color: AppColors.success),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            [
                              address.shortLine,
                              'PIN ${address.pinCode}',
                            ].where((part) => part.isNotEmpty).join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') _openEditor(address);
                              if (value == 'delete') _delete(address);
                              if (value == 'default') {
                                LocationService.setDefaultAddress(
                                  userId: widget.appState.userUid!,
                                  addressId: address.id,
                                ).then((_) => _load());
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'default',
                                child: Text('Set as default'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                          onTap: () => _useAddress(address),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _AddressEditorSheet extends StatefulWidget {
  const _AddressEditorSheet({required this.appState, this.existing});

  final AppState appState;
  final CustomerAddress? existing;

  @override
  State<_AddressEditorSheet> createState() => _AddressEditorSheetState();
}

class _AddressEditorSheetState extends State<_AddressEditorSheet> {
  late final TextEditingController _label =
      TextEditingController(text: widget.existing?.label ?? 'Home');
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.receiverName ?? '');
  late final TextEditingController _phone =
      TextEditingController(text: widget.existing?.phone ?? '');
  late final TextEditingController _line1 =
      TextEditingController(text: widget.existing?.line1 ?? '');
  late final TextEditingController _line2 =
      TextEditingController(text: widget.existing?.line2 ?? '');
  late final TextEditingController _landmark =
      TextEditingController(text: widget.existing?.landmark ?? '');
  late final TextEditingController _pin =
      TextEditingController(text: widget.existing?.pinCode ?? '');
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    _name.dispose();
    _phone.dispose();
    _line1.dispose();
    _line2.dispose();
    _landmark.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = widget.appState.userUid;
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      await LocationService.saveAddress(
        addressId: widget.existing?.id,
        userId: uid,
        address: CustomerAddress(
          id: widget.existing?.id ?? '',
          label: _label.text.trim(),
          pinCode: _pin.text.trim(),
          receiverName: _name.text.trim(),
          phone: _phone.text.trim(),
          line1: _line1.text.trim(),
          line2: _line2.text.trim(),
          landmark: _landmark.text.trim(),
          lat: widget.existing?.lat,
          lng: widget.existing?.lng,
          locationId: widget.existing?.locationId,
          isDefault: widget.existing?.isDefault ?? false,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Could not save the address. Check your '
                  'connection and try again.'),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing == null ? 'Add address' : 'Edit address',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _label,
                decoration: const InputDecoration(
                  labelText: 'Label (Home, Work…)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pin,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validateIndianPin,
                decoration: const InputDecoration(
                  labelText: 'PIN code',
                  counterText: '',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _line1,
                decoration: const InputDecoration(
                  labelText: 'House / flat / street',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _line2,
                decoration: const InputDecoration(
                  labelText: 'Area / locality (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _landmark,
                decoration: const InputDecoration(
                  labelText: 'Landmark (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Receiver name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: _busy ? 'Saving…' : 'Save address',
                onPressed: _busy ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Service unavailable / temporarily suspended
// ---------------------------------------------------------------------------
class ServiceIssueScreen extends StatefulWidget {
  const ServiceIssueScreen({
    required this.appState,
    required this.inactive,
    required this.pinCode,
    required this.title,
    required this.subtitle,
    this.lat,
    this.lng,
    super.key,
  });

  final AppState appState;
  final bool inactive;
  final String pinCode;
  final String title;
  final String subtitle;
  final double? lat;
  final double? lng;

  @override
  State<ServiceIssueScreen> createState() => _ServiceIssueScreenState();
}

class _ServiceIssueScreenState extends State<ServiceIssueScreen> {
  bool _notified = false;
  bool _sending = false;

  Future<void> _notifyMe() async {
    if (_notified || _sending) return;
    setState(() => _sending = true);
    try {
      await LocationService.requestAreaService(
        pinCode: widget.pinCode,
        rawAddress: [widget.title, widget.subtitle]
            .where((part) => part.isNotEmpty)
            .join(', '),
        lat: widget.lat,
        lng: widget.lng,
        phone: widget.appState.userPhone ?? '',
        userId: widget.appState.userUid,
      );
      if (mounted) setState(() => _notified = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(
                'Could not save your request right now. Please try again '
                'later.',
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pickedArea = [
      widget.title,
      widget.subtitle,
    ].where((part) => part.trim().isNotEmpty).join(', ');
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go('/location-search'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Change location'),
                ),
              ),
              const Spacer(),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.warning.withValues(alpha: .12),
                  ),
                  child: Icon(
                    widget.inactive
                        ? Icons.engineering_rounded
                        : Icons.location_off_rounded,
                    size: 52,
                    color: AppColors.warning,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                widget.inactive
                    ? 'Service is paused in your area'
                    : 'Sorry! $appName is not available in your area yet.',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              if (pickedArea.isNotEmpty) ...[
                Text(
                  pickedArea,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                widget.inactive
                    ? 'We’re making things better here. Delivery will resume '
                        'soon — please check back a little later.'
                    : 'We’re growing one neighbourhood at a time. Tell us '
                        'where you are and we’ll do our best to reach you.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              if (widget.inactive)
                PrimaryButton(
                  label: 'Check again',
                  icon: Icons.refresh_rounded,
                  onPressed: () => resolveAndApplyLocation(
                    context,
                    widget.appState,
                    pinCode: widget.pinCode,
                    title: widget.title,
                    subtitle: widget.subtitle,
                    lat: widget.lat,
                    lng: widget.lng,
                  ),
                )
              else
                PrimaryButton(
                  label: _notified
                      ? 'We’ll notify you ✓'
                      : _sending
                          ? 'Saving…'
                          : 'Notify me when available',
                  icon: _notified ? null : Icons.notifications_active_rounded,
                  onPressed: _notified || _sending ? null : _notifyMe,
                ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/location-search'),
                child: const Text(
                  'Choose a different location',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
