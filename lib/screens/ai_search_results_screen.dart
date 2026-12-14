import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../cubits/search_cubit.dart';
import '../models/developer_model.dart';
import '../models/project_model.dart';
import '../models/collaboration_request_model.dart';
import '../services/ai_search_service.dart';
import '../services/email_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/security_validator.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'project_form_screen.dart';
import 'similar_projects_screen.dart';

class AiSearchResultsScreen extends StatefulWidget {
  final ProjectModel? project;
  final String? targetCountry;

  const AiSearchResultsScreen({super.key, this.project, this.targetCountry});

  @override
  State<AiSearchResultsScreen> createState() => _AiSearchResultsScreenState();
}

class _AiSearchResultsScreenState extends State<AiSearchResultsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AiSearchService _aiSearchService = AiSearchService();
  final EmailService _emailService = EmailService();
  List<DeveloperModel> _firestoreDevelopers = [];
  bool _isLoadingFirestore = false;
  final Set<String> _sentRequests = {};
  final int _selectedIndex = 2;
  String _selectedCountryFilter = 'All';

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    if (index == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      );
    } else if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProjectFormScreen()),
      );
    } else if (index == 2) {
      // Already on Co. Developers screen
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SimilarProjectsScreen()),
      );
    } else if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MessagesScreen()),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.targetCountry != null && widget.targetCountry!.isNotEmpty) {
      _selectedCountryFilter = widget.targetCountry!;
    }
    if (widget.project != null) {
      // Trigger real AI + GitHub search via SearchCubit
      context.read<SearchCubit>().searchCollaborators(widget.project!);
    } else {
      // Load real registered developers from Firestore if opened directly from bottom nav
      _loadFirestoreDevelopers();
    }
  }

  Future<void> _loadFirestoreDevelopers() async {
    setState(() => _isLoadingFirestore = true);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    try {
      final list = await _firestoreService.getDevelopers(
        excludeUid: currentUserId,
        developmentTrack: widget.project?.developmentTrack,
      );
      if (mounted) {
        setState(() {
          _firestoreDevelopers = list;
          _isLoadingFirestore = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching developers from Firestore: $e");
      if (mounted) {
        setState(() => _isLoadingFirestore = false);
      }
    }
  }

  Future<void> _launchGithubUrl(String urlString) async {
    final uri = SecurityValidator.normalizeAndValidateExternalUrl(
      urlString,
      allowedHosts: {'github.com'},
    );
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid or unsafe GitHub URL')),
        );
      }
      return;
    }
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open GitHub profile.')),
        );
      }
    }
  }

  void _showProfileDetailModal(DeveloperModel dev, {ProjectModel? activeProject}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutBack,
          tween: Tween<double>(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, (1.0 - value) * 50),
              child: Transform.scale(
                scale: 0.9 + (value * 0.1),
                child: child,
              ),
            );
          },
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(ctx).padding.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                CircleAvatar(
                  radius: 40,
                  backgroundColor: const Color(0xFFE2E8F0),
                  backgroundImage: dev.avatarUrl != null && dev.avatarUrl!.startsWith('http')
                      ? NetworkImage(dev.avatarUrl!)
                      : null,
                  child: dev.avatarUrl == null || !dev.avatarUrl!.startsWith('http')
                      ? Text(
                          dev.name.isNotEmpty ? dev.name[0] : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 28,
                            color: Color(0xFF0F172A),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  dev.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dev.role} • ${dev.experience}${dev.country != null && dev.country!.isNotEmpty ? ' • ${dev.country}' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (dev.matchScore != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${dev.matchScore}% Match Score',
                      style: const TextStyle(
                        color: Color(0xFF16A34A),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${dev.projectsWorkedOn}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Projects',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 30, color: const Color(0xFFE2E8F0)),
                      Column(
                        children: [
                          Text(
                            dev.experience.isNotEmpty ? dev.experience : '4 yrs',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Experience',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 30, color: const Color(0xFFE2E8F0)),
                      Column(
                        children: [
                          Text(
                            dev.availability != null && dev.availability!.isNotEmpty
                                ? dev.availability!
                                : '2 mo',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Availability',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (dev.skills.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Skills & Tech Stack',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: dev.skills
                        .map(
                          (skill) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              skill,
                              style: const TextStyle(
                                color: Color(0xFF2563EB),
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Color(0xFF0F172A)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.code_rounded, color: Color(0xFF0F172A)),
                        label: const Text(
                          'Open GitHub Profile',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _launchGithubUrl(dev.githubUrl);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _sendRequest(DeveloperModel developer, {ProjectModel? activeProject}) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to send collaboration requests.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (developer.id == currentUser.uid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You cannot send a collaboration request to yourself.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    final targetProject = activeProject ?? widget.project;
    final projectTitle = targetProject?.projectName ?? 'Open-Source Collaboration';
    final senderName = (currentUser.displayName != null &&
            currentUser.displayName!.trim().isNotEmpty)
        ? currentUser.displayName!.trim()
        : 'Developer';
    final collabMessage =
        'I would like to collaborate on $projectTitle!';

    try {
      final request = CollaborationRequestModel(
        id: '',
        senderId: currentUser.uid,
        senderName: senderName,
        senderAvatarUrl: currentUser.photoURL,
        receiverId: developer.id,
        projectId: targetProject?.id ?? '',
        projectName: projectTitle,
        status: 'pending',
        lastMessage: collabMessage,
        timestamp: DateTime.now(),
      );

      await _firestoreService.sendCollaborationRequest(request);

      // Trigger FCM / Local Notification alert
      await NotificationService().showLocalNotification(
        title: 'Collaboration Request Sent! 🚀',
        body: 'Sent request to ${developer.name} for $projectTitle.',
      );

      // Resolve developer's public email from GitHub and launch email with CC copy
      final devEmail = await _aiSearchService.fetchDeveloperGithubEmail(
        developer.githubUrl,
        fallbackEmail: developer.email,
      );

      final emailBody =
          'Hi ${developer.name},\n\n'
          'I found your profile on DevSync (${developer.githubUrl}) and would like to invite you to collaborate on "$projectTitle".\n'
          '${targetProject != null && targetProject.description.isNotEmpty ? "\nProject Description:\n${targetProject.description}\n" : ""}'
          '\nBest regards,\n$senderName';

      bool emailLaunched = false;
      if (devEmail != null) {
        emailLaunched = await _emailService.launchCollaborationEmail(
          toEmail: devEmail,
          ccEmail: EmailService.defaultCopyEmail,
          developerName: developer.name,
          projectName: projectTitle,
          senderName: senderName,
          message: emailBody,
        );
      }

      if (mounted) {
        setState(() {
          _sentRequests.add(developer.id);
        });

        if (devEmail != null && emailLaunched) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Request saved & email draft opened for $devEmail (CC: ${EmailService.defaultCopyEmail}).',
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else if (devEmail != null && !emailLaunched) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Request saved! No email app available to send to $devEmail.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Request saved in DevSync! ${developer.name} has no public email on GitHub.',
              ),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Send Copy to Me',
                textColor: Colors.white,
                onPressed: () {
                  _emailService.launchCollaborationEmail(
                    toEmail: EmailService.defaultCopyEmail,
                    ccEmail: '',
                    developerName: developer.name,
                    projectName: projectTitle,
                    senderName: senderName,
                    message:
                        'Developer: ${developer.name}\nGitHub: ${developer.githubUrl}\n\n$emailBody',
                  );
                },
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send collaboration request.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildFilterHeader() {
    const countries = [
      'All',
      'Egypt',
      'United States',
      'United Kingdom',
      'Canada',
      'Germany',
      'France',
      'India',
      'Saudi Arabia',
      'United Arab Emirates',
      'Jordan',
      'Australia',
      'Brazil',
      'Spain',
      'Italy',
      'Japan',
      'Other',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_outlined, color: Color(0xFF0066FF), size: 20),
          const SizedBox(width: 8),
          const Text(
            'Country:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCountryFilter,
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF0066FF), size: 20),
                  isExpanded: true,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                  items: countries.map((c) {
                    return DropdownMenuItem<String>(
                      value: c,
                      child: Text(c == 'All' ? 'All Countries 🌐' : c),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCountryFilter = val);
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeveloperList(List<DeveloperModel> developers, {ProjectModel? activeProject}) {
    final filteredDevelopers = _selectedCountryFilter == 'All'
        ? developers
        : developers.where((d) {
            final devCountry = (d.country != null && d.country!.isNotEmpty) ? d.country! : 'Egypt';
            return devCountry.toLowerCase() == _selectedCountryFilter.toLowerCase();
          }).toList();

    return Column(
      children: [
        _buildFilterHeader(),
        Expanded(
          child: filteredDevelopers.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          _selectedCountryFilter == 'All'
                              ? 'No Developers Found'
                              : 'No Developers Found in "$_selectedCountryFilter"',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedCountryFilter == 'All'
                              ? (activeProject != null
                                  ? 'No GitHub developers matched "${activeProject.projectName}". Try refining your project skills or track.'
                                  : 'Create a project in the Projects tab to run a real AI GitHub search.')
                              : 'Try selecting a different country filter or resetting to All Countries.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066FF),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: Icon(
                            _selectedCountryFilter == 'All' ? Icons.add : Icons.refresh,
                            color: Colors.white,
                          ),
                          label: Text(
                            _selectedCountryFilter == 'All'
                                ? 'Create New Project Search'
                                : 'Show All Countries',
                            style: const TextStyle(color: Colors.white),
                          ),
                          onPressed: () {
                            if (_selectedCountryFilter != 'All') {
                              setState(() => _selectedCountryFilter = 'All');
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProjectFormScreen()),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredDevelopers.length,
                  itemBuilder: (context, index) {
                    final dev = filteredDevelopers[index];
                    return TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 500 + (index * 120)),
                      curve: Curves.easeOutBack,
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(0, (1.0 - value) * 40),
                          child: Transform.scale(
                            scale: 0.85 + (value * 0.15),
                            child: Opacity(
                              opacity: value.clamp(0.0, 1.0),
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: _buildDeveloperCard(dev, activeProject: activeProject),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDeveloperCard(DeveloperModel dev, {ProjectModel? activeProject}) {
    final isSent = _sentRequests.contains(dev.id);
    final visibleSkills = dev.skills.take(3).toList();
    final overflowCount = dev.skills.length > 3 ? dev.skills.length - 3 : 0;
    final String countryText =
        (dev.country != null && dev.country!.isNotEmpty) ? dev.country! : 'Egypt';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.05),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Profile Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _showProfileDetailModal(dev, activeProject: activeProject),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFFE2E8F0),
                  backgroundImage: dev.avatarUrl != null && dev.avatarUrl!.startsWith('http')
                      ? NetworkImage(dev.avatarUrl!)
                      : null,
                  child: dev.avatarUrl == null || !dev.avatarUrl!.startsWith('http')
                      ? Text(
                          dev.name.isNotEmpty ? dev.name[0] : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF0F172A),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showProfileDetailModal(dev, activeProject: activeProject),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dev.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dev.role} • ${dev.experience}',
                        style: const TextStyle(
                          color: Color(0xFF2563EB),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Color(0xFF0066FF),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              '$countryText • Remote',
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (dev.matchScore != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${dev.matchScore}% match',
                    style: const TextStyle(
                      color: Color(0xFF16A34A),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // 2. Skill Pills Row
          if (dev.skills.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...visibleSkills.map(
                  (skill) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        color: Color(0xFF2563EB),
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                if (overflowCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '+$overflowCount',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // 3. 3-Column Stats Grid
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${dev.projectsWorkedOn}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Projects',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 24, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        dev.experience.isNotEmpty ? dev.experience : '4 yrs',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Experience',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 24, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        dev.availability != null && dev.availability!.isNotEmpty
                            ? dev.availability!
                            : '2 mo',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Availability',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // 4. Action Links Row
          Row(
            children: [
              GestureDetector(
                onTap: () => _launchGithubUrl(dev.githubUrl),
                child: const Row(
                  children: [
                    Icon(Icons.code_rounded, size: 18, color: Color(0xFF0F172A)),
                    SizedBox(width: 6),
                    Text(
                      'GitHub',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              GestureDetector(
                onTap: () => _showProfileDetailModal(dev, activeProject: activeProject),
                child: const Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 16, color: Color(0xFF2563EB)),
                    SizedBox(width: 6),
                    Text(
                      'View Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 5. Full Width Animated "Send Request" Button with Bounce
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isSent ? const Color(0xFF10B981) : const Color(0xFF0066FF),
                foregroundColor: Colors.white,
                elevation: isSent ? 0 : 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: isSent
                  ? null
                  : () => _sendRequest(dev, activeProject: activeProject),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.elasticOut,
                    ),
                    child: child,
                  );
                },
                child: Row(
                  key: ValueKey<bool>(isSent),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isSent ? Icons.check_circle_rounded : Icons.send_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isSent ? 'Request Sent! 🎉' : 'Send Request',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Co. Developers'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.travel_explore, color: Color(0xFF0066FF)),
            tooltip: 'Similar Market Projects',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SimilarProjectsScreen(
                    project: widget.project,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.mark_email_unread_outlined),
            tooltip: 'View Requests',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MessagesScreen()),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<SearchCubit, SearchState>(
        builder: (context, state) {
          if (state is SearchLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'AI Agent is scanning real GitHub profiles...',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }

          if (state is SearchError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    if (widget.project != null) ...[
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => context
                            .read<SearchCubit>()
                            .searchCollaborators(widget.project!),
                        child: const Text('Retry AI Search'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          if (state is SearchSuccess) {
            return _buildDeveloperList(state.developers, activeProject: state.project);
          }

          // SearchInitial state
          if (_isLoadingFirestore) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildDeveloperList(_firestoreDevelopers);
        },
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF0066FF),
          unselectedItemColor: const Color(0xFF64748B),
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment),
              label: 'Projects',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.group_outlined),
              activeIcon: Icon(Icons.group),
              label: 'Co. Developers',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.travel_explore),
              activeIcon: Icon(Icons.travel_explore),
              label: 'Similar Projects',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: 'Messages',
            ),
          ],
        ),
      ),
    );
  }
}
