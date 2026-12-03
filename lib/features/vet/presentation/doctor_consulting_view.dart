import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_scope.dart';
import '../../../core/widgets/app_photo.dart';
import '../../../core/models/doctor.dart';
import '../../../core/models/appointment.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/data/mock_data.dart';

class DoctorConsultingView extends StatefulWidget {
  const DoctorConsultingView({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<DoctorConsultingView> createState() => _DoctorConsultingViewState();
}

class _DoctorConsultingViewState extends State<DoctorConsultingView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Appointment? _activeChatAppt; // holds the appt currently in Chat Cabin mode
  AppBackScope? _backScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backScope = AppBackScope.maybeOf(context);
    _backScope?.onRegister(1, _handleBackPressed);
  }

  bool _handleBackPressed() {
    if (_activeChatAppt != null) {
      setState(() => _activeChatAppt = null);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_activeChatAppt != null) {
      return _buildChatCabin(context, _activeChatAppt!);
    }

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
          'Tele-Vet & Health Hub',
          style: AppTheme.headingStyle(fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          labelColor: AppTheme.primaryCharcoal,
          unselectedLabelColor: Colors.grey.shade400,
          indicatorColor: AppTheme.brandTeal,
          indicatorSize: TabBarIndicatorSize.tab,
          labelStyle: AppTheme.headingStyle(fontSize: 12),
          tabs: const [
            Tab(text: '🩺 Telehealth Clinic', icon: Icon(Icons.medical_services_outlined, size: 20)),
            Tab(text: '📋 Health Record Diary', icon: Icon(Icons.assignment_outlined, size: 20)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTelehealthClinicSection(context),
          _buildHealthLogsSection(context),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _backScope?.onUnregister(1);
    _tabController.dispose();
    super.dispose();
  }

  // --- TAB 1: Telehealth Clinic UI ---
  Widget _buildTelehealthClinicSection(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return ListView(
          padding: const EdgeInsets.all(12),
          physics: const BouncingScrollPhysics(),
          children: [
            // Scheduled Appointments Header
            if (provider.appointments.isNotEmpty) ...[
              Text('Your Scheduled Appointments', style: AppTheme.headingStyle(fontSize: 14)),
              const SizedBox(height: 8),
              ...provider.appointments.map((appt) {
                return _buildAppointmentCard(context, appt);
              }),
              const SizedBox(height: 16),
            ],

            // Available Doctors List Header
            Text('Available Clinical Experts Today', style: AppTheme.headingStyle(fontSize: 14)),
            const SizedBox(height: 4),
            Text('Instant slot bookings with real-time text chat guidance.', style: AppTheme.bodyStyle(fontSize: 11)),
            const SizedBox(height: 10),
            ...initialDoctors.map((doc) {
              return _buildDoctorCard(context, doc);
            }),
          ],
        );
      },
    );
  }

  Widget _buildAppointmentCard(BuildContext context, Appointment appt) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppPhoto(appt.doctorImage, size: 50, fallback: Icons.medical_services_outlined),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(appt.doctorName, style: AppTheme.headingStyle(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text('Reason: ${appt.reason}', style: AppTheme.bodyStyle(fontSize: 11)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 10, color: AppTheme.brandOrange),
                      const SizedBox(width: 4),
                      Text(
                        appt.dateTime.replaceAll('T', ' '),
                        style: AppTheme.monoStyle(fontSize: 9, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brandTeal,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () {
                    setState(() {
                      _activeChatAppt = appt;
                    });
                  },
                  child: const Text('Connect', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () => context.read<AppProvider>().cancelAppointment(appt.id),
                  child: const Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 10)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorCard(BuildContext context, Doctor doc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppPhoto(doc.image, size: 64, fallback: Icons.medical_services_outlined),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.name, style: AppTheme.headingStyle(fontSize: 14)),
                      Text(doc.specialty, style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandTeal, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 14),
                          const SizedBox(width: 2),
                          Text('${doc.rating}', style: AppTheme.monoStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 12),
                          Text('₹${doc.consultationFee.toStringAsFixed(2)} fee', style: AppTheme.monoStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              doc.description,
              style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AVAILABILITY', style: AppTheme.monoStyle(fontSize: 7, color: Colors.grey)),
                    Text(doc.availability[0], style: AppTheme.bodyStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryCharcoal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _openBookingSheet(context, doc),
                  child: const Text('Book Consult', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openBookingSheet(BuildContext context, Doctor doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return _BookingForm(doctor: doc);
      },
    );
  }

  // --- Live Consultation Chat Cabin ---
  Widget _buildChatCabin(BuildContext context, Appointment currentAppt) {
    // Keep checking provider's latest chat log for this appointment
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        // Find latest version of currentAppt
        final latestIdx = provider.appointments.indexWhere((a) => a.id == currentAppt.id);
        final appt = latestIdx >= 0 ? provider.appointments[latestIdx] : currentAppt;

        final textController = TextEditingController();
        final scrollController = ScrollController();

        // Scroll to bottom helper
        void scrollToBottom() {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (scrollController.hasClients) {
              scrollController.animateTo(
                scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }

        // Trigger scroll on build
        WidgetsBinding.instance.addPostFrameCallback((_) => scrollToBottom());

        return Scaffold(
          backgroundColor: AppTheme.bgBase,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.primaryCharcoal),
              onPressed: () {
                setState(() {
                  _activeChatAppt = null;
                });
              },
            ),
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AppPhoto(appt.doctorImage, size: 32, fallback: Icons.medical_services_outlined),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appt.doctorName, style: AppTheme.headingStyle(fontSize: 12)),
                      Row(
                        children: [
                          Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text('Online Consultation', style: AppTheme.bodyStyle(fontSize: 9, color: Colors.green, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              // Notice banner
              Container(
                color: Colors.amber.shade50,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 14, color: AppTheme.brandOrange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This clinic console is powered by our simulated AI vet node matching DVM clinical training.',
                        style: AppTheme.bodyStyle(fontSize: 9, color: Colors.orange.shade900),
                      ),
                    ),
                  ],
                ),
              ),

              // Chat Bubble Feed
              Expanded(
                child: appt.chatHistory.isEmpty
                    ? _buildChatWelcomeFeed(appt)
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: appt.chatHistory.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, idx) {
                          final msg = appt.chatHistory[idx];
                          final isUser = msg['role'] == 'user';
                          return _buildChatBubble(msg['text'] ?? '', isUser);
                        },
                      ),
              ),

              // Preset pills shortcuts
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildPresetPill(appt.id, '🐶 Severe Diarrhea', provider, scrollToBottom),
                      _buildPresetPill(appt.id, '🍖 Raw Diet Transition', provider, scrollToBottom),
                      _buildPresetPill(appt.id, '🏥 Vaccine Boosters', provider, scrollToBottom),
                    ],
                  ),
                ),
              ),
              Container(color: AppTheme.borderGray, height: 1),

              // Bottom Input Bar
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: textController,
                          style: AppTheme.bodyStyle(fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Discuss symptoms or dietary habits...',
                            hintStyle: AppTheme.bodyStyle(fontSize: 12, color: Colors.grey.shade400),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            filled: true,
                            fillColor: AppTheme.bgBase,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (val) {
                            if (val.trim().isEmpty) return;
                            provider.sendChatMessage(appt.id, val.trim());
                            textController.clear();
                            scrollToBottom();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryCharcoal,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white, size: 16),
                          onPressed: () {
                            final val = textController.text;
                            if (val.trim().isEmpty) return;
                            provider.sendChatMessage(appt.id, val.trim());
                            textController.clear();
                            scrollToBottom();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChatWelcomeFeed(Appointment appt) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: AppPhoto(appt.doctorImage, size: 64),
            ),
            const SizedBox(height: 12),
            Text(
              'Session Connected with ${appt.doctorName}',
              style: AppTheme.headingStyle(fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              'Welcome! Describe symptoms, behavior anomalies, or diet questions for Cooper. Our clinical responder is ready to assist.',
              textAlign: TextAlign.center,
              style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 20),
            Text(
              'Tap one of the shortcut presets below to initialize consultation instantly!',
              style: AppTheme.monoStyle(fontSize: 8, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetPill(String apptId, String query, AppProvider provider, VoidCallback callback) {
    return GestureDetector(
      onTap: () {
        provider.sendChatMessage(apptId, query);
        callback();
      },
      child: Container(
        margin: const EdgeInsets.only(right: 6.0),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.bgPeach,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Text(
          query,
          style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildChatBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.primaryCharcoal : Colors.white,
          border: isUser ? null : Border.all(color: AppTheme.borderGray),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 16),
          ),
        ),
        child: isUser
            ? Text(
                text,
                style: AppTheme.bodyStyle(fontSize: 12, color: Colors.white),
              )
            : _renderMarkdownText(text),
      ),
    );
  }

  // Simple Markdown Parsing Renderer for AI Vet Consultation replies
  Widget _renderMarkdownText(String raw) {
    final List<TextSpan> spans = [];

    // Simple custom regex replacement logic
    // Detect bold markers **bold**
    final parts = raw.split('**');
    for (int i = 0; i < parts.length; i++) {
      final text = parts[i];
      final isBold = i % 2 == 1;

      // Handle bullets in parts
      if (text.contains('\n- ') || text.contains('\n1. ')) {
        // Render bullet structures nicely
        final subparts = text.split('\n');
        for (final sub in subparts) {
          if (sub.startsWith('- ') || RegExp(r'^\d+\. ').hasMatch(sub)) {
            spans.add(
              TextSpan(
                text: '\n$sub',
                style: AppTheme.bodyStyle(
                  fontSize: 12,
                  color: Colors.teal.shade800,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          } else {
            spans.add(
              TextSpan(
                text: '\n$sub',
                style: AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            );
          }
        }
      } else {
        spans.add(
          TextSpan(
            text: text,
            style: isBold
                ? AppTheme.bodyStyle(fontSize: 11, color: AppTheme.primaryCharcoal, fontWeight: FontWeight.bold)
                : AppTheme.bodyStyle(fontSize: 11, color: Colors.grey.shade700),
          ),
        );
      }
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }

  // --- TAB 2: Health Logs & Vaccines UI ---
  Widget _buildHealthLogsSection(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return ListView(
          padding: const EdgeInsets.all(12),
          physics: const BouncingScrollPhysics(),
          children: [
            // Companion Info Summary Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Row(
                  children: [
                    ClipOval(
                      child: AppPhoto(provider.petProfile.avatar, size: 56, fallback: Icons.pets),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            provider.petProfile.name,
                            style: AppTheme.headingStyle(fontSize: 15),
                          ),
                          Text(
                            '${provider.petProfile.breed} • ${provider.petProfile.age} Years Old',
                            style: AppTheme.bodyStyle(fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppTheme.bgPeach, borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              'Weight Class: ${provider.petProfile.weight} kg',
                              style: AppTheme.monoStyle(fontSize: 8, color: AppTheme.brandOrange, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Vaccination Card Checklist
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Core Vaccination Status', style: AppTheme.headingStyle(fontSize: 13)),
                        TextButton.icon(
                          onPressed: () {
                            provider.sendVaccinationReminderAlert();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Vaccination alert sent to phone notifications'),
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.notifications_active_outlined, size: 13, color: AppTheme.brandTeal),
                          label: Text(
                            'Send Alert',
                            style: AppTheme.bodyStyle(
                              fontSize: 10,
                              color: AppTheme.brandTeal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Essential immunizations tracker for your canine.', style: AppTheme.bodyStyle(fontSize: 10)),
                    const SizedBox(height: 10),
                    _buildVaccineRow(
                      context,
                      'Rabies Booster (3-Year)',
                      provider.hasVaccineRecord('rabies'),
                    ),
                    _buildVaccineRow(context, 'DHPP Triple Defense (Parvo/Distemper)', true),
                    _buildVaccineRow(
                      context,
                      'Bordetella Annual Shot (Kennel Cough)',
                      provider.hasVaccineRecord('bordetella') ||
                          provider.hasVaccineRecord('kennel'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Health Log Form Trigger button
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _openAddHealthRecordDialog(context),
              icon: const Icon(Icons.add, color: Colors.white, size: 16),
              label: const Text('Add Health Log Entry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            const SizedBox(height: 16),

            // History Log Lists
            Text('Historical Health Records Log', style: AppTheme.headingStyle(fontSize: 14)),
            const SizedBox(height: 8),
            if (provider.healthRecords.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text('No records cataloged.', style: AppTheme.bodyStyle(fontSize: 11)),
                ),
              )
            else
              ...provider.healthRecords.map((rec) {
                IconData icon = Icons.bookmark_outline;
                Color color = Colors.grey;

                if (rec.type == 'vaccine') {
                  icon = Icons.vaccines_outlined;
                  color = Colors.green;
                } else if (rec.type == 'weight') {
                  icon = Icons.scale_outlined;
                  color = Colors.indigo;
                } else if (rec.type == 'medication') {
                  icon = Icons.medication_outlined;
                  color = Colors.orange;
                } else if (rec.type == 'appointment') {
                  icon = Icons.calendar_today_outlined;
                  color = Colors.teal;
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: AppTheme.borderGray),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.1),
                      child: Icon(icon, color: color, size: 18),
                    ),
                    title: Text(rec.title, style: AppTheme.headingStyle(fontSize: 12)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rec.details, style: AppTheme.bodyStyle(fontSize: 10)),
                        const SizedBox(height: 2),
                        Text(rec.date, style: AppTheme.monoStyle(fontSize: 8, color: Colors.grey)),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (rec.value != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppTheme.bgBase, borderRadius: BorderRadius.circular(4), border: Border.all(color: AppTheme.borderGray)),
                            child: Text(
                              '${rec.value}',
                              style: AppTheme.monoStyle(fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                          onPressed: () => provider.deleteHealthRecord(rec.id),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildVaccineRow(BuildContext context, String title, bool checked) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 14, color: checked ? Colors.green : Colors.grey),
              const SizedBox(width: 6),
              Text(
                title,
                style: AppTheme.bodyStyle(fontSize: 11, fontWeight: checked ? FontWeight.bold : FontWeight.normal),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: checked ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              checked ? 'Active' : 'Due booster',
              style: AppTheme.monoStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: checked ? Colors.green.shade700 : Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openAddHealthRecordDialog(BuildContext context) {
    final typeController = ValueNotifier<String>('vaccine');
    final titleController = TextEditingController();
    final detailsController = TextEditingController();
    final valueController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Add Health Record Log', style: AppTheme.headingStyle(fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<String>(
                  valueListenable: typeController,
                  builder: (context, type, child) {
                    return DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Record Type'),
                      items: const [
                        DropdownMenuItem(value: 'vaccine', child: Text('Vaccine Booster')),
                        DropdownMenuItem(value: 'weight', child: Text('Weight Check')),
                        DropdownMenuItem(value: 'medication', child: Text('Medication Dose')),
                        DropdownMenuItem(value: 'appointment', child: Text('Appointment Note')),
                      ],
                      onChanged: (val) => typeController.value = val ?? 'vaccine',
                    );
                  },
                ),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Record Title (e.g. Bordetella Vaccine)'),
                  style: AppTheme.bodyStyle(fontSize: 12),
                ),
                TextField(
                  controller: detailsController,
                  decoration: const InputDecoration(labelText: 'Short Description/Notes'),
                  style: AppTheme.bodyStyle(fontSize: 12),
                ),
                TextField(
                  controller: valueController,
                  decoration: const InputDecoration(labelText: 'Log Value Metric (e.g. 28.5 kg, 1 Dose)'),
                  style: AppTheme.bodyStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryCharcoal),
              onPressed: () {
                if (titleController.text.trim().isEmpty) return;
                context.read<AppProvider>().addHealthRecord(
                      typeController.value,
                      titleController.text.trim(),
                      detailsController.text.trim(),
                      valueController.text.trim().isEmpty ? null : valueController.text.trim(),
                    );
                Navigator.pop(context);
              },
              child: const Text('Log Entry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}

// Appointment Slot Booking Form Sheet
class _BookingForm extends StatefulWidget {
  final Doctor doctor;
  const _BookingForm({required this.doctor});

  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  String _selectedDate = DateTime.now().toIso8601String().split('T')[0];
  String _selectedSlot = '10:00 AM';
  final _reasonController = TextEditingController(text: 'General puppy routine checkup');

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;

    // Next 3 dates presets
    final dates = List.generate(3, (idx) {
      final day = DateTime.now().add(Duration(days: idx));
      return day.toIso8601String().split('T')[0];
    });

    final slots = ['09:30 AM', '10:00 AM', '11:15 AM', '02:00 PM', '03:30 PM'];

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 16 + viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Schedule Consult: ${widget.doctor.name}',
            style: AppTheme.headingStyle(fontSize: 15),
          ),
          const Divider(height: 16),
          const SizedBox(height: 6),

          // Date Selector
          Text('Select Appointment Date', style: AppTheme.headingStyle(fontSize: 11)),
          const SizedBox(height: 6),
          Row(
            children: dates.map((d) {
              final active = _selectedDate == d;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDate = d),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.primaryCharcoal : Colors.white,
                      border: Border.all(color: active ? AppTheme.primaryCharcoal : AppTheme.borderGray),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: AppTheme.monoStyle(
                        fontSize: 10,
                        color: active ? Colors.white : Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Slot Selector
          Text('Select Availability Hour Slot', style: AppTheme.headingStyle(fontSize: 11)),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: slots.map((s) {
                final active = _selectedSlot == s;
                return GestureDetector(
                  onTap: () => setState(() => _selectedSlot = s),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6.0),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.brandOrange : Colors.white,
                      border: Border.all(color: active ? AppTheme.brandOrange : AppTheme.borderGray),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      s,
                      style: AppTheme.bodyStyle(
                        fontSize: 10,
                        color: active ? Colors.white : Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),

          // Reason Field
          TextField(
            controller: _reasonController,
            decoration: const InputDecoration(labelText: 'Primary Symptoms / Reason description', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            style: AppTheme.bodyStyle(fontSize: 12),
          ),
          const SizedBox(height: 16),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandTeal,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (_reasonController.text.trim().isEmpty) return;
              
              final finalDateTime = '${_selectedDate}T$_selectedSlot';
              context.read<AppProvider>().bookAppointment(
                    widget.doctor.id,
                    finalDateTime,
                    _reasonController.text.trim(),
                  );
              Navigator.pop(context);
            },
            child: const Text('Confirm Schedule', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
