import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/core/theme.dart';
import 'package:taskflow/core/widgets/glass_card.dart';
import 'package:taskflow/features/auth/presentation/providers/auth_provider.dart';
import 'package:taskflow/features/profile_settings/presentation/providers/settings_provider.dart';
import 'package:taskflow/features/tasks/presentation/providers/tasks_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _pickColor(Color initialColor) async {
    final selectedColor = await showDialog<Color>(
      context: context,
      builder: (context) => _ColorSchemeSeedDialog(initialColor: initialColor),
    );

    if (selectedColor == null) return;

    await ref
        .read(settingsProvider.notifier)
        .updateColorSchemeSeed(selectedColor);
  }

  String _formatColor(Color color) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0');
    return '#${hex.substring(2).toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final settings = ref.watch(settingsProvider);
    final tasksState = ref.watch(tasksProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final subtitleColor = isDark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;
    final displayName = user?.name.trim().isNotEmpty == true
        ? user!.name.trim()
        : 'User';
    final avatarInitial = displayName[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: primary.withValues(alpha: 0.1),
                        child: Text(
                          avatarInitial,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        displayName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(color: subtitleColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                Text(
                  'Task Summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Text(
                              '${tasksState.totalTasksCount}',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total Tasks',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Text(
                              '${tasksState.completedTasksCount}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.secondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Completed',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Text(
                  'Preferences',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: settings.isDarkMode,
                        onChanged: (val) => ref
                            .read(settingsProvider.notifier)
                            .toggleDarkMode(val),
                        title: const Text('Dark Mode'),
                        secondary: const Icon(Icons.dark_mode_outlined),
                        activeThumbColor: primary,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        onTap: () => _pickColor(settings.colorSchemeSeed),
                        leading: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: settings.colorSchemeSeed,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.darkBorder
                                  : AppTheme.lightBorder,
                            ),
                          ),
                        ),
                        title: const Text('Theme Color'),
                        subtitle: Text(_formatColor(settings.colorSchemeSeed)),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        value: settings.notificationsEnabled,
                        onChanged: (val) => ref
                            .read(settingsProvider.notifier)
                            .toggleNotifications(val),
                        title: const Text('Reminders & Alerts'),
                        secondary: const Icon(Icons.notifications_none_rounded),
                        activeThumbColor: primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const SizedBox(height: 32),

                ElevatedButton.icon(
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.danger.withValues(alpha: 0.1),
                    foregroundColor: AppTheme.danger,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppTheme.danger, width: 1),
                    ),
                    elevation: 0,
                  ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorSchemeSeedDialog extends StatefulWidget {
  final Color initialColor;

  const _ColorSchemeSeedDialog({required this.initialColor});

  @override
  State<_ColorSchemeSeedDialog> createState() => _ColorSchemeSeedDialogState();
}

class _ColorSchemeSeedDialogState extends State<_ColorSchemeSeedDialog> {
  late HSVColor _selectedColor;

  @override
  void initState() {
    super.initState();
    _selectedColor = HSVColor.fromColor(widget.initialColor);
  }

  @override
  Widget build(BuildContext context) {
    final color = _selectedColor.toColor();
    final theme = Theme.of(context);
    final swatches = [
      AppTheme.defaultColorSchemeSeed,
      AppTheme.info,
      AppTheme.secondary,
      AppTheme.warning,
      AppTheme.danger,
      const Color(0xFF8B5CF6),
    ];

    return AlertDialog(
      title: const Text('Theme Color'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: swatches.map((swatch) {
                final isSelected = swatch.toARGB32() == color.toARGB32();
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedColor = HSVColor.fromColor(swatch);
                    });
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.outlineVariant,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _ColorSlider(
              label: 'Hue',
              value: _selectedColor.hue,
              max: 360,
              onChanged: (value) {
                setState(() {
                  _selectedColor = _selectedColor.withHue(value);
                });
              },
            ),
            _ColorSlider(
              label: 'Saturation',
              value: _selectedColor.saturation,
              max: 1,
              onChanged: (value) {
                setState(() {
                  _selectedColor = _selectedColor.withSaturation(value);
                });
              },
            ),
            _ColorSlider(
              label: 'Value',
              value: _selectedColor.value,
              max: 1,
              onChanged: (value) {
                setState(() {
                  _selectedColor = _selectedColor.withValue(value);
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(AppTheme.defaultColorSchemeSeed),
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(color),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _ColorSlider extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  const _ColorSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 76, child: Text(label)),
        Expanded(
          child: Slider(value: value, min: 0, max: max, onChanged: onChanged),
        ),
      ],
    );
  }
}
