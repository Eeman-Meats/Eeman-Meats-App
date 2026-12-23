import 'package:flutter/material.dart';

import '../../core/icons.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/vector_art.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/location_service.dart';
import '../../widgets/common.dart';
import '../../widgets/shop.dart';

/// 19 · Addresses
class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  static final List<VShape> _mini = [
    vr(0, 0, 342, 150, fill: const Color(0xFFF7FAFC)),
    vr(200, 86, 90, 50, rx: 12, fill: const Color(0xFFE6F7FC)),
    vp('M0 40H342M0 110H342M70 0V150M180 0V150M300 0V150', stroke: const Color(0xFFFFFFFF), sw: 12),
    vp('M0 75H342M125 0V150M240 0V150', stroke: const Color(0xCCFFFFFF), sw: 5),
    vr(86, 52, 26, 44, rx: 6, fill: const Color(0xFFDBEAF0)),
    vr(250, 52, 38, 16, rx: 6, fill: const Color(0xFFDBEAF0)),
    vr(10, 52, 48, 16, rx: 6, fill: const Color(0xFFDBEAF0)),
  ];

  static AppIcon _icon(String k) => switch (k) {
    'home' => AppIcon.home,
    'work' => AppIcon.briefcase,
    'heart' => AppIcon.heart,
    _ => AppIcon.pin,
  };

  Future<void> _add(BuildContext context) =>
      showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _AddressSheet());

  Future<void> _edit(BuildContext context, Address address) =>
      showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => _AddressSheet(initial: address));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            TopBar(
              title: 'Addresses',
              trailing: RoundButton(
                icon: AppIcon.plus,
                bg: AppColors.forest,
                fg: AppColors.lime,
                tooltip: 'Add address',
                onTap: () => _add(context),
              ),
            ),
            const SizedBox(height: 16),
            Entrance(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 150,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      return Stack(
                        children: [
                          VectorArt(_mini, viewBox: const Size(342, 150), width: c.maxWidth, height: 150),
                          Center(child: Pulse(size: 72, color: AppColors.lime.withValues(alpha: 0.6))),
                          Center(
                            child: Entrance(
                              delay: const Duration(milliseconds: 150),
                              offset: const Offset(0, -40),
                              scale: 0.6,
                              child: Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.forest,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.white, width: 3),
                                ),
                                child: Ic(_icon(app.currentAddress.icon), size: 20, color: AppColors.lime),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (final (i, a) in app.addresses.indexed)
              Padding(
                key: ValueKey(a.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: Entrance(
                  delay: Entrance.step(i, startMs: 120, stepMs: 70),
                  child: _AddressCard(
                    address: a,
                    selected: a.id == app.defaultAddress,
                    icon: _icon(a.icon),
                    onTap: () => app.setDefaultAddress(a.id),
                    onEdit: () => _edit(context, a),
                    onDelete: () => _delete(context, a),
                  ),
                ),
              ),
            Entrance(
              delay: const Duration(milliseconds: 400),
              child: Pressable(
                scale: 0.98,
                onTap: () => _add(context),
                child: DashedBorder(
                  color: AppColors.leaf,
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Ic(AppIcon.plus, size: 18, color: AppColors.leafDark),
                        const SizedBox(width: 8),
                        Text(
                          'Add new address',
                          style: ts(15, w: W.bold, c: AppColors.leafDark),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Address address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete address?'),
        content: Text('Remove “${address.label}” from your saved addresses?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton.tonal(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    ) ?? false;
    if (!confirmed || !context.mounted) return;
    final ok = await AppScope.read(context).deleteAddress(address.id);
    if (context.mounted && !ok) showToast(context, AppScope.read(context).authError ?? 'Unable to delete address');
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.selected, required this.icon, required this.onTap, required this.onEdit, required this.onDelete});
  final Address address;
  final bool selected;
  final AppIcon icon;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: SoftCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      border: selected ? AppColors.forest : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon, bg: address.tint, fg: address.color, size: 46, iconSize: 22, radius: 16),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(address.label, style: ts(15, w: W.bold)),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      child: selected
                          ? const Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: Pill('Default', bg: AppColors.lime, fg: AppColors.forest, size: 10, ph: 8, pv: 3),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  address.lines,
                  style: ts(13, w: W.medium, c: AppColors.muted, lh: 19),
                ),
              ],
            ),
          ),
          Column(
            children: [
              RadioDot(selected: selected),
              const SizedBox(height: 14),
              Pressable(
                onTap: onEdit,
                child: const Ic(AppIcon.pencil, size: 17, color: AppColors.forest),
              ),
              const SizedBox(height: 10),
              Pressable(
                onTap: onDelete,
                child: const Ic(AppIcon.trash, size: 17, color: AppColors.berry),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Owns its controllers so they outlive the sheet's closing animation.
class _AddressSheet extends StatefulWidget {
  const _AddressSheet({this.initial});
  final Address? initial;
  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  final _label = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController(text: 'Chennai');
  final _postalCode = TextEditingController(text: '600001');
  final _search = TextEditingController();
  bool _locating = false;
  String _iconKey = 'pin';

  bool get _editing => widget.initial != null;

  @override
  void dispose() {
    _label.dispose();
    _street.dispose();
    _city.dispose();
    _postalCode.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final address = widget.initial;
    if (address != null) {
      _label.text = address.label;
      _street.text = address.line1;
      _city.text = address.city;
      _postalCode.text = address.postalCode;
      _iconKey = address.icon;
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final location = await LocationService.current();
      if (!mounted) return;
      _street.text = location.street;
      _city.text = location.city;
      _postalCode.text = location.postalCode;
      showToast(context, 'Current location detected');
    } on LocationException catch (error) {
      if (mounted) showToast(context, error.message);
    } catch (_) {
      if (mounted) showToast(context, 'Unable to detect your location. Enter it manually.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _searchLocation() async {
    if (_search.text.trim().isEmpty) return;
    setState(() => _locating = true);
    try {
      final location = await LocationService.search(_search.text);
      if (!mounted) return;
      _street.text = location.street;
      _city.text = location.city;
      _postalCode.text = location.postalCode;
      showToast(context, 'Location found');
    } on LocationException catch (error) {
      if (mounted) showToast(context, error.message);
    } catch (_) {
      if (mounted) showToast(context, 'No matching location found.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (_street.text.trim().isEmpty) {
      showToast(context, 'Add a street address first');
      return;
    }
    final app = AppScope.read(context);
    final label = _label.text.trim().isEmpty ? 'New place' : _label.text.trim();
    final saved = _editing
        ? await app.updateAddress(widget.initial!, label: label, line1: _street.text.trim(), city: _city.text.trim(), postalCode: _postalCode.text.trim(), icon: _iconKey)
        : await app.addAddress(label, _street.text.trim(), city: _city.text.trim(), postalCode: _postalCode.text.trim(), icon: _iconKey);
    if (!mounted) return;
    if (!saved) {
      showToast(context, AppScope.read(context).authError ?? 'Unable to save address');
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetHandle(),
        const SizedBox(height: 16),
        Text(_editing ? 'Edit address' : 'New address', style: ts(22, w: W.black)),
        const SizedBox(height: 16),
        PrimaryButton(label: _locating ? 'Detecting location…' : 'Use current location', onTap: _locating ? null : _useCurrentLocation),
        const SizedBox(height: 10),
        AppTextField(icon: AppIcon.search, hint: 'Search an address or landmark', controller: _search, textInputAction: TextInputAction.search, onSubmitted: (_) => _searchLocation()),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _locating ? null : _searchLocation, child: const Text('Search location'))),
        const SizedBox(height: 8),
        Text('Address type', style: ts(13, w: W.bold, c: AppColors.muted)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final option in [('home', AppIcon.home, 'Home'), ('work', AppIcon.briefcase, 'Work'), ('pin', AppIcon.pin, 'Other')])
              ChoiceChip(label: Text(option.$3), avatar: Ic(option.$2, size: 16), selected: _iconKey == option.$1, onSelected: (_) => setState(() => _iconKey = option.$1)),
          ],
        ),
        const SizedBox(height: 10),
        AppTextField(
          icon: AppIcon.pencil,
          hint: 'Label (e.g. Gym, Studio)',
          controller: _label,
          autofocus: true,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        AppTextField(
          icon: AppIcon.pin,
          hint: 'Street, number, apartment',
          controller: _street,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: AppTextField(icon: AppIcon.pin, hint: 'City', controller: _city, textInputAction: TextInputAction.next)),
            const SizedBox(width: 10),
            SizedBox(width: 120, child: AppTextField(icon: AppIcon.pin, hint: 'Postal code', controller: _postalCode, keyboardType: TextInputType.number, textInputAction: TextInputAction.done)),
          ],
        ),
        const SizedBox(height: 18),
        PrimaryButton(label: _editing ? 'Update address' : 'Save address', onTap: _save),
      ],
    ),
  );
}
