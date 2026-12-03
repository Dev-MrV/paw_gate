import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/pet_photos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_photo.dart';
import '../../../core/providers/app_provider.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  // Editing controllers
  late TextEditingController _nameController;
  late TextEditingController _breedController;
  late TextEditingController _ageController;
  late TextEditingController _weightController;
  late String _selectedAvatar;

  bool _isSavingProfile = false;
  bool _isBackupLoading = false;
  String _backupError = '';
  int _alertSeedIndex = 0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _nameController = TextEditingController(text: provider.petProfile.name);
    _breedController = TextEditingController(text: provider.petProfile.breed);
    _ageController = TextEditingController(text: provider.petProfile.age.toString());
    _weightController = TextEditingController(text: provider.petProfile.weight.toString());
    _selectedAvatar = resolvePetPhoto(provider.petProfile.avatar);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgBase,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.primaryCharcoal),
                tooltip: 'Back',
                onPressed: widget.onBack,
              )
            : null,
        title: Text(
          'Identity & Settings',
          style: AppTheme.headingStyle(fontSize: 18),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: AppTheme.borderGray, height: 1.0),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.all(12),
            physics: const BouncingScrollPhysics(),
            children: [
              // 1. DATABASE CLOUD SYNCHRONIZER
              _buildSyncCard(context, provider),
              const SizedBox(height: 12),

              // 2. PET IDENTITY SETTING FORM
              _buildPetIdentityCard(context, provider),
              const SizedBox(height: 12),

              // 3. PUSH ALERT NOTIFICATION CENTER
              _buildNotificationCard(context, provider),
            ],
          );
        },
      ),
    );
  }

  // --- Widget: Synchronizer Card ---
  Widget _buildSyncCard(BuildContext context, AppProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.cloud_queue, color: Colors.teal, size: 16),
                    const SizedBox(width: 6),
                    Text('Cloud Synchronizer', style: AppTheme.headingStyle(fontSize: 12)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: provider.isOnline ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        provider.isOnline ? Icons.wifi : Icons.wifi_off,
                        size: 10,
                        color: provider.isOnline ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        provider.isOnline ? 'Online Mode' : 'Offline Cache',
                        style: AppTheme.monoStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                          color: provider.isOnline ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.bgBase,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderGray),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Offline Mode Support: When disconnected, your changes are buffered in memory and saved to device SharedPreferences. Sync to save to database once connection returns.',
                    style: AppTheme.bodyStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text('● Pending sync buffer nodes: ${provider.pendingSyncCount}', style: AppTheme.monoStyle(fontSize: 8, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text('● Last Firebase sync check: ${provider.lastBackupTime}', style: AppTheme.monoStyle(fontSize: 8, color: Colors.grey.shade500)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: provider.isOnline ? Colors.red.shade200 : Colors.green.shade200),
                      backgroundColor: provider.isOnline ? Colors.red.shade50 : Colors.green.shade50,
                    ),
                    onPressed: () => provider.toggleOnline(),
                    child: Text(
                      provider.isOnline ? 'Go Offline' : 'Go Online',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: provider.isOnline ? Colors.red.shade700 : Colors.green.shade700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryCharcoal,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _isBackupLoading
                        ? null
                        : () async {
                            setState(() {
                              _isBackupLoading = true;
                              _backupError = '';
                            });
                            try {
                              await provider.performCloudBackup();
                            } catch (e) {
                              setState(() {
                                _backupError = e.toString().replaceFirst('Exception: ', '');
                              });
                            } finally {
                              setState(() {
                                _isBackupLoading = false;
                              });
                            }
                          },
                    child: _isBackupLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 1.5),
                          )
                        : const Text('Cloud Sync', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            if (_backupError.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(_backupError, style: AppTheme.monoStyle(fontSize: 8, color: Colors.red, fontWeight: FontWeight.bold)),
            ],
          ],
        ),
      ),
    );
  }

  // --- Widget: Pet Profile Form ---
  Widget _buildPetIdentityCard(BuildContext context, AppProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.settings_accessibility, color: Colors.indigo, size: 16),
                const SizedBox(width: 6),
                Text('Pet Health Profile Settings', style: AppTheme.headingStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),

            // Avatar select list
            Text('Profile photo', style: AppTheme.bodyStyle(fontSize: 9, color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: petPhotos.length,
                itemBuilder: (context, index) {
                  final choice = petPhotos.entries.elementAt(index);
                  final active = _selectedAvatar == choice.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Semantics(
                      selected: active,
                      child: Tooltip(
                        message: choice.value,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _selectedAvatar = choice.key),
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active ? AppTheme.brandTeal : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: ClipOval(
                              child: AppPhoto(choice.key, size: 52, fallback: Icons.pets),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Form inputs
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Pet Name', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                    style: AppTheme.bodyStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _breedController,
                    decoration: const InputDecoration(labelText: 'Breed Class', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                    style: AppTheme.bodyStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age (Years)', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                    style: AppTheme.bodyStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Weight (Kilograms)', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                    style: AppTheme.bodyStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _isSavingProfile
                  ? null
                  : () async {
                      if (_nameController.text.trim().isEmpty || _breedController.text.trim().isEmpty) return;
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => _isSavingProfile = true);
                      await Future.delayed(const Duration(milliseconds: 800));

                      provider.updatePetProfile(
                        name: _nameController.text.trim(),
                        breed: _breedController.text.trim(),
                        age: int.tryParse(_ageController.text) ?? 3,
                        weight: double.tryParse(_weightController.text) ?? 28.5,
                        avatar: _selectedAvatar,
                      );

                      if (mounted) {
                        setState(() => _isSavingProfile = false);
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Pet metrics updated!'), behavior: SnackBarBehavior.floating),
                        );
                      }
                    },
              child: _isSavingProfile
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 1.5),
                    )
                  : const Text('Update Pet Metrics', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // --- Widget: Notification Center ---
  Widget _buildNotificationCard(BuildContext context, AppProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_none, color: Colors.orange, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Push Notification Center',
                          style: AppTheme.headingStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    final list = [
                      (
                        title: '🚚 Order #ord_4821 Arriving Soon!',
                        body: 'Out for delivery: Pedigree Adult Chicken & Vegetables ×1 to ${provider.userAddress}.',
                        type: 'order',
                      ),
                      (
                        title: '💉 Vaccination Due for ${provider.petProfile.name}',
                        body: 'Bordetella Annual Shot (Kennel Cough) booster is due. Open Tele-Vet to book or log completion.',
                        type: 'vaccine',
                      ),
                      (
                        title: '🩺 Consultation Reminder',
                        body: 'Dr. Sarah Lawson, DVM has a Tele-Vet checkup slot ready for ${provider.petProfile.name}.',
                        type: 'appointment',
                      ),
                      (
                        title: '⚡ Flash Sale Event!',
                        body: 'Premium Indestructible Chew bones are 30% off for the next 20 minutes!',
                        type: 'sale',
                      ),
                    ];
                    final pick = list[_alertSeedIndex % list.length];
                    _alertSeedIndex++;
                    provider.triggerPushNotification(pick.title, pick.body, pick.type);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    side: const BorderSide(color: AppTheme.borderGray),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: const Text('Send Phone Alert', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.brandOrange)),
                ),
              ],
            ),
            if (!provider.phoneNotificationsEnabled) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.bgPeach,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_off_outlined, size: 14, color: AppTheme.brandOrange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Enable phone notifications for order, vaccine, and vet alerts.',
                        style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.primaryCharcoal),
                      ),
                    ),
                    TextButton(
                      onPressed: () => provider.enablePhoneNotifications(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Enable',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.brandOrange),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),

            if (provider.notifications.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Notification log queue is clear.',
                  textAlign: TextAlign.center,
                  style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade400, fontWeight: FontWeight.bold),
                ),
              )
            else ...[
              Column(
                children: provider.notifications.map((note) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    padding: const EdgeInsets.all(10.0),
                    decoration: BoxDecoration(
                      color: note.read ? Colors.grey.shade50.withValues(alpha: 0.5) : AppTheme.bgPeach.withValues(alpha: 0.7),
                      border: Border.all(color: note.read ? AppTheme.borderGray : Colors.orange.shade100),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.title,
                                style: AppTheme.headingStyle(
                                  fontSize: 11,
                                  color: note.read ? Colors.grey.shade600 : AppTheme.primaryCharcoal,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(note.message, style: AppTheme.bodyStyle(fontSize: 10, color: Colors.grey.shade600)),
                              const SizedBox(height: 4),
                              Text(
                                note.createdAt.split('T')[1].substring(0, 5),
                                style: AppTheme.monoStyle(fontSize: 7, color: Colors.grey.shade400),
                              ),
                            ],
                          ),
                        ),
                        if (!note.read) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              minimumSize: Size.zero,
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: AppTheme.borderGray),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            ),
                            onPressed: () => provider.markNotificationAsRead(note.id),
                            child: const Text('Read', style: TextStyle(fontSize: 8, color: Colors.grey)),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => provider.clearNotifications(),
                  child: Text('Clear All Logs', style: AppTheme.monoStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
