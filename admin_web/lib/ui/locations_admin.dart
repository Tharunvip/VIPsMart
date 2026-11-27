import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:vipsmart_admin/core/admin_backend.dart';
import 'package:vipsmart_admin/data/marketplace_store.dart';

/// Admin sign-in gate. Uses Supabase email/password auth; membership of the
/// `admin_roles` table is verified server-side before the console opens.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({required this.store, super.key});

  final MarketplaceStore store;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // A restored session still has to prove it is an admin; if it is, the
    // router lets the console open on the next redirect pass.
    AdminBackend.isSignedInAsAdmin().then((admin) {
      if (admin && mounted) context.go('/admin');
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AdminBackend.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (mounted) context.go('/admin');
    } catch (error) {
      setState(() {
        _busy = false;
        _error = error is Exception
            ? error
                  .toString()
                  .split('Exception: ')
                  .last
                  .replaceAll(RegExp(r'^Exception:\s*'), '')
            : 'Sign-in failed. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 38,
                      color: Color(0xFFB08B2E),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'VIPsMart Admin',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign in with your administrator account to manage '
                      'delivery locations, catalog and orders.',
                      style: TextStyle(color: Color(0xFF748078), fontSize: 13),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Admin email',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (value) =>
                          (value ?? '').contains('@')
                          ? null
                          : 'Enter your admin email address',
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline_rounded),
                      ),
                      validator: (value) =>
                          (value ?? '').length >= 6
                          ? null
                          : 'Enter your password',
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFE57373),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _busy ? null : _signIn,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login_rounded, size: 18),
                      label: Text(_busy ? 'Signing in…' : 'Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Serviceable locations management: delivery areas, PIN codes, fees, and
/// which shops / categories / products serve each area. Everything here is
/// gated by RLS on the `admin_roles` table server-side.
class LocationsAdminPanel extends StatefulWidget {
  const LocationsAdminPanel({required this.store, super.key});

  final MarketplaceStore store;

  @override
  State<LocationsAdminPanel> createState() => _LocationsAdminPanelState();
}

class _LocationsAdminPanelState extends State<LocationsAdminPanel> {
  List<AdminLocation>? _locations;
  List<Map<String, Object?>>? _areaRequests;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final locations = await AdminBackend.fetchLocations();
      final requests = await AdminBackend.fetchAreaRequests();
      if (mounted) {
        setState(() {
          _locations = locations;
          _areaRequests = requests;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not load locations: is your account signed in '
              'with admin permissions?';
        });
      }
    }
  }

  Future<void> _openEditor([AdminLocation? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _LocationEditorDialog(existing: existing),
    );
    if (saved == true) _load();
  }

  Future<void> _toggleActive(AdminLocation location, bool value) async {
    try {
      await AdminBackend.upsertLocation(
        AdminLocation(
          id: location.id,
          name: location.name,
          state: location.state,
          district: location.district,
          city: location.city,
          isActive: value,
          deliveryFee: location.deliveryFee,
          minOrderValue: location.minOrderValue,
          estDeliveryMinutes: location.estDeliveryMinutes,
          pinCodes: location.pinCodes,
        ),
      );
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update the location.')),
        );
      }
    }
  }

  Future<void> _openCoverage(AdminLocation location) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _CoverageDialog(
        store: widget.store,
        location: location,
      ),
    );
    _load();
  }

  Future<void> _confirmDelete(AdminLocation location) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${location.name}?'),
        content: const Text(
          'Customers in this area will see “service not available” until a '
          'new location is configured.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await AdminBackend.deleteLocation(location.id);
        _load();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not delete the location.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locations = _locations;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Delivery areas under your control. Customers can order '
                  'only from active areas whose PIN codes you list here.',
                  style: const TextStyle(color: Color(0xFF748078), fontSize: 13),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add location'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(_error!),
              ),
            )
          else if (locations == null)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (locations.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(Icons.location_off_rounded,
                        size: 40, color: Color(0xFF748078)),
                    const SizedBox(height: 12),
                    const Text(
                      'No serviceable locations yet',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Add your first delivery area so customers there can '
                      'start ordering.',
                      style: TextStyle(color: Color(0xFF748078), fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            ...locations.map(
              (location) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  location.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                if (location.regionLabel.isNotEmpty)
                                  Text(
                                    location.regionLabel,
                                    style: const TextStyle(
                                      color: Color(0xFF748078),
                                      fontSize: 12.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Text(
                            'Active',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF748078),
                            ),
                          ),
                          Switch(
                            value: location.isActive,
                            onChanged: (value) =>
                                _toggleActive(location, value),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') _openEditor(location);
                              if (value == 'coverage') _openCoverage(location);
                              if (value == 'delete') _confirmDelete(location);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'coverage',
                                child: Text('Shops & catalog'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final pin in location.pinCodes)
                            Chip(
                              label: Text(pin),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (location.pinCodes.isEmpty)
                            const Text(
                              'No PIN codes yet — customers cannot check this '
                              'area',
                              style: TextStyle(
                                color: Color(0xFFE57373),
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Delivery fee ₹${location.deliveryFee.toStringAsFixed(0)}'
                        '  ·  Min order ₹${location.minOrderValue.toStringAsFixed(0)}'
                        '  ·  ETA ~${location.estDeliveryMinutes} min',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF748078),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          Text(
            'Area requests ("notify me")',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          Card(
            child: (_areaRequests == null || _areaRequests!.isEmpty)
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No customer requests yet.',
                      style: TextStyle(color: Color(0xFF748078)),
                    ),
                  )
                : Column(
                    children: [
                      for (final request in _areaRequests!.take(50))
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.mark_email_unread_rounded,
                              size: 18, color: Color(0xFFB08B2E)),
                          title: Text(
                            'PIN ${request['pin_code'] ?? '—'}'
                            '${(request['raw_address'] as String?)?.isNotEmpty == true ? ' · ${request['raw_address']}' : ''}',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                          subtitle: Text(
                            'Requested ${request['created_at'] ?? ''}',
                            style: const TextStyle(fontSize: 11.5),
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

class _LocationEditorDialog extends StatefulWidget {
  const _LocationEditorDialog({this.existing});

  final AdminLocation? existing;

  @override
  State<_LocationEditorDialog> createState() => _LocationEditorDialogState();
}

class _LocationEditorDialogState extends State<_LocationEditorDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _stateCtrl =
      TextEditingController(text: widget.existing?.state ?? '');
  late final TextEditingController _district =
      TextEditingController(text: widget.existing?.district ?? '');
  late final TextEditingController _city =
      TextEditingController(text: widget.existing?.city ?? '');
  late final TextEditingController _pins = TextEditingController(
    text: widget.existing?.pinCodes.join(', ') ?? '',
  );
  late double _fee = widget.existing?.deliveryFee ?? 29;
  late double _minOrder = widget.existing?.minOrderValue ?? 0;
  late int _eta = widget.existing?.estDeliveryMinutes ?? 35;
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final location = AdminLocation(
        id: widget.existing?.id ?? '',
        name: _name.text.trim(),
        state: _stateCtrl.text.trim(),
        district: _district.text.trim(),
        city: _city.text.trim(),
        isActive: widget.existing?.isActive ?? true,
        deliveryFee: _fee,
        minOrderValue: _minOrder,
        estDeliveryMinutes: _eta,
      );
      await AdminBackend.upsertLocation(location);
      // Resolve the id (new inserts need it for the PIN codes).
      final locations = await AdminBackend.fetchLocations();
      final saved = locations.firstWhere(
        (candidate) =>
            candidate.name == location.name &&
            candidate.city == location.city,
        orElse: () => locations.firstWhere(
          (candidate) => candidate.id == widget.existing?.id,
          orElse: () => location,
        ),
      );
      await AdminBackend.setPinCodes(
        saved.id,
        _pins.text.split(RegExp(r'[,\s]+')),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null
          ? 'Add serviceable location'
          : 'Edit ${widget.existing!.name}'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Location name (e.g. Indiranagar)',
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isNotEmpty
                      ? null
                      : 'Name is required',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _city,
                        decoration: const InputDecoration(
                          labelText: 'City / town',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _district,
                        decoration: const InputDecoration(
                          labelText: 'District',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _stateCtrl,
                        decoration: const InputDecoration(
                          labelText: 'State',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pins,
                  decoration: const InputDecoration(
                    labelText: 'PIN codes (comma separated)',
                    hintText: '560038, 560006',
                    helperText: 'Customers can order only from these PIN '
                        'codes while the location is active.',
                  ),
                  validator: (value) {
                    final pins = (value ?? '')
                        .split(RegExp(r'[,\s]+'))
                        .where((pin) => pin.trim().isNotEmpty)
                        .toList();
                    if (pins.isEmpty) return 'Add at least one PIN code';
                    final valid = RegExp(r'^[1-9][0-9]{5}$');
                    return pins.every(valid.hasMatch)
                        ? null
                        : 'All PIN codes must be 6 digits';
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _NumberField(
                        label: 'Delivery fee (₹)',
                        value: _fee,
                        onChanged: (value) => _fee = value,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _NumberField(
                        label: 'Min order (₹)',
                        value: _minOrder,
                        onChanged: (value) => _minOrder = value,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _NumberField(
                        label: 'ETA (minutes)',
                        value: _eta.toDouble(),
                        onChanged: (value) => _eta = value.round(),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFE57373)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _save,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_rounded, size: 17),
          label: Text(_busy ? 'Saving…' : 'Save location'),
        ),
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      onChanged: (text) {
        final parsed = double.tryParse(text.trim());
        if (parsed != null) onChanged(parsed);
      },
    );
  }
}

class _CoverageDialog extends StatefulWidget {
  const _CoverageDialog({required this.store, required this.location});

  final MarketplaceStore store;
  final AdminLocation location;

  @override
  State<_CoverageDialog> createState() => _CoverageDialogState();
}

class _CoverageDialogState extends State<_CoverageDialog> {
  AdminLocationCoverage? _coverage;
  Set<String>? _categories;
  Set<String>? _products;
  Set<String>? _shops;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final coverage = await AdminBackend.fetchCoverage(widget.location.id);
      if (!mounted) return;
      setState(() {
        _coverage = coverage;
        _categories = coverage.categories.toSet();
        _products = coverage.productIds.toSet();
        _shops = coverage.shopNames.toSet();
      });
    } catch (_) {
      if (mounted) {
        setState(() => _coverage = AdminLocationCoverage(
          categories: const [],
          productIds: const [],
          shopNames: const [],
        ));
      }
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await AdminBackend.setCategories(
        widget.location.id,
        _categories?.toList() ?? const [],
      );
      await AdminBackend.setProducts(
        widget.location.id,
        _products?.toList() ?? const [],
      );
      await AdminBackend.setShops(
        widget.location.id,
        _shops?.toList() ?? const [],
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coverage = _coverage;
    return AlertDialog(
      title: Text('Shops & catalog · ${widget.location.name}'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: coverage == null
            ? const Center(child: CircularProgressIndicator())
            : DefaultTabController(
                length: 3,
                child: Column(
                  children: [
                    const TabBar(
                      tabs: [
                        Tab(text: 'Shops'),
                        Tab(text: 'Categories'),
                        Tab(text: 'Products'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _CheckList(
                            values: widget.store.shops
                                .map((shop) => shop.name)
                                .toList(),
                            selected: _shops ?? {},
                            onChanged: (next) =>
                                setState(() => _shops = next),
                          ),
                          _CheckList(
                            values: widget.store.shopCategories
                                .map((category) => category.name)
                                .toList(),
                            selected: _categories ?? {},
                            onChanged: (next) =>
                                setState(() => _categories = next),
                          ),
                          _CheckList(
                            values: widget.store.products
                                .map((product) => product.id)
                                .toList(),
                            labels: widget.store.products
                                .map((product) => product.name)
                                .toList(),
                            selected: _products ?? {},
                            onChanged: (next) =>
                                setState(() => _products = next),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _save,
          icon: const Icon(Icons.save_rounded, size: 17),
          label: Text(_busy ? 'Saving…' : 'Save coverage'),
        ),
      ],
    );
  }
}

class _CheckList extends StatelessWidget {
  const _CheckList({
    required this.values,
    this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> values;
  final List<String>? labels;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const Center(
        child: Text(
          'Nothing in the catalog yet.',
          style: TextStyle(color: Color(0xFF748078)),
        ),
      );
    }
    return StatefulBuilder(
      builder: (context, setState) => ListView.builder(
        itemCount: values.length,
        itemBuilder: (context, index) {
          final value = values[index];
          return CheckboxListTile(
            dense: true,
            value: selected.contains(value),
            title: Text(
              labels == null || index >= labels!.length
                  ? value
                  : labels![index],
              style: const TextStyle(fontSize: 13.5),
            ),
            onChanged: (checked) {
              final next = {...selected};
              if (checked == true) {
                next.add(value);
              } else {
                next.remove(value);
              }
              onChanged(next);
            },
          );
        },
      ),
    );
  }
}
