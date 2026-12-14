import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../cubits/similar_projects_cubit.dart';
import '../models/project_model.dart';
import '../models/similar_project_model.dart';
import '../utils/security_validator.dart';
import 'ai_search_results_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart' hide GitHubLogoPainter;
import 'project_form_screen.dart' hide GitHubLogoPainter;

class SimilarProjectsScreen extends StatefulWidget {
  final ProjectModel? project;
  final String? initialName;
  final String? initialDescription;

  const SimilarProjectsScreen({
    super.key,
    this.project,
    this.initialName,
    this.initialDescription,
  });

  @override
  State<SimilarProjectsScreen> createState() => _SimilarProjectsScreenState();
}

class _SimilarProjectsScreenState extends State<SimilarProjectsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  bool _isInputExpanded = true;
  final int _selectedIndex = 3; // Similar Projects context

  @override
  void initState() {
    super.initState();
    final name = widget.project?.projectName ?? widget.initialName ?? '';
    final desc = widget.project?.description ?? widget.initialDescription ?? '';

    _nameController = TextEditingController(text: name);
    _descriptionController = TextEditingController(text: desc);

    if (name.isNotEmpty || desc.isNotEmpty) {
      _isInputExpanded = false; // Collapse input if prefilled so cards are immediately visible
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerSearch();
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final desc = _descriptionController.text.trim();

    if (name.isEmpty && desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a project name or description'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    context.read<SimilarProjectsCubit>().searchSimilarProjects(
          projectName: name,
          description: desc,
          languagesAndTools: widget.project?.languagesAndTools,
          frameworksAndPlatforms: widget.project?.frameworksAndPlatforms,
        );
  }

  Future<void> _launchUrl(String urlString) async {
    final uri = SecurityValidator.normalizeAndValidateExternalUrl(
      urlString,
      allowedHosts: {'github.com'},
    );
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid or unsafe repository URL')),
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
          const SnackBar(content: Text('Could not open repository URL.')),
        );
      }
    }
  }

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
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AiSearchResultsScreen()),
      );
    } else if (index == 3) {
      // Already on Similar Projects
    } else if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MessagesScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Similar Projects',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'AI Market GitHub Repositories',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF0066FF)),
            tooltip: 'Re-run Search',
            onPressed: _triggerSearch,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInputCard(),
              const SizedBox(height: 16),
              BlocBuilder<SimilarProjectsCubit, SimilarProjectsState>(
                builder: (context, state) {
                  if (state is SimilarProjectsLoading) {
                    return _buildLoadingWidget();
                  }
                  if (state is SimilarProjectsError) {
                    return _buildErrorWidget(state.message);
                  }
                  if (state is SimilarProjectsSuccess) {
                    if (state.projects.isEmpty) {
                      return _buildEmptyWidget();
                    }
                    return _buildResultsList(state.projects);
                  }
                  return _buildInitialStateWidget();
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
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

  Widget _buildInputCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isInputExpanded = !_isInputExpanded;
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF0066FF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Project Market Request',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          _nameController.text.isNotEmpty
                              ? 'Target: ${_nameController.text}'
                              : 'Enter name & description to scan GitHub',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isInputExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: const Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),
          if (_isInputExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 12),
                  const Text(
                    'Project Name',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'e.g. AI Code Assistant, DevSync',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0066FF)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Project Description',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText:
                          'Describe core features, tech stack, and goals to match open-source market repos...',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF0066FF)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _triggerSearch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.search, color: Colors.white, size: 18),
                      label: const Text(
                        'AI Search GitHub Market',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF0066FF)),
          SizedBox(height: 20),
          Text(
            'AI Agent Scanning GitHub...',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Searching open-source market repositories and evaluating technical similarity...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 14),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _triggerSearch,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Retry Search'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066FF),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialStateWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(Icons.travel_explore, size: 56, color: Colors.blue.shade400),
          const SizedBox(height: 16),
          const Text(
            'Discover Similar Projects on the Market',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter your project name and description above to let AI search GitHub for existing open-source repositories and market solutions.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _isInputExpanded = true;
              });
            },
            icon: const Icon(Icons.edit_note, size: 18),
            label: const Text('Start Project Request'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066FF),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off, size: 48, color: Color(0xFF94A3B8)),
          SizedBox(height: 12),
          Text(
            'No Similar Repositories Found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try tweaking your project name or adding more descriptive keywords in the description.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList(List<SimilarProjectModel> projects) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Market Repositories (${projects.length})',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF0F172A),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'AI Ranked',
                style: TextStyle(
                  color: Color(0xFF15803D),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: projects.length,
          itemBuilder: (context, index) {
            final repo = projects[index];
            return _buildProjectCard(repo);
          },
        ),
      ],
    );
  }

  Widget _buildProjectCard(SimilarProjectModel repo) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          const BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // GitHub Logo Container
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: CustomPaint(
                      size: Size(22, 22),
                      painter: GitHubLogoPainter(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        repo.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (repo.ownerAvatarUrl.isNotEmpty)
                            CircleAvatar(
                              radius: 8,
                              backgroundImage: NetworkImage(repo.ownerAvatarUrl),
                            ),
                          if (repo.ownerAvatarUrl.isNotEmpty)
                            const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '@${repo.ownerLogin}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // AI Similarity Score Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: repo.matchScore >= 85
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: repo.matchScore >= 85
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt,
                        size: 14,
                        color: repo.matchScore >= 85
                            ? const Color(0xFF059669)
                            : const Color(0xFF2563EB),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${repo.matchScore}% Match',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: repo.matchScore >= 85
                              ? const Color(0xFF059669)
                              : const Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Description
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              repo.description,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF334155),
                height: 1.4,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const SizedBox(height: 12),

          // Tech Stack & Topics Chips
          if (repo.topics.isNotEmpty || repo.language.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (repo.language.isNotEmpty)
                    _buildTagChip(repo.language, isLanguage: true),
                  ...repo.topics.take(4).map((t) => _buildTagChip(t)),
                ],
              ),
            ),

          const SizedBox(height: 12),

          // Metrics bar (Stars, Forks, Updated)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, size: 16, color: Color(0xFFEAB308)),
                const SizedBox(width: 4),
                Text(
                  _formatNumber(repo.stars),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.alt_route, size: 16, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Text(
                  _formatNumber(repo.forks),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                const Spacer(),
                if (repo.updatedAt.isNotEmpty)
                  Text(
                    'Updated ${repo.updatedAt}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
              ],
            ),
          ),

          // AI Market Insight Box
          if (repo.aiSummary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    color: Color(0xFF0284C7),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AI Market Insight',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          repo.aiSummary,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0F172A),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Action Button Footer
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton.icon(
                onPressed: () => _launchUrl(repo.repoUrl),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0066FF),
                  side: const BorderSide(color: Color(0xFF0066FF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text(
                  'Explore Repository on GitHub',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTagChip(String label, {bool isLanguage = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isLanguage ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isLanguage ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isLanguage ? FontWeight.bold : FontWeight.w500,
          color: isLanguage ? const Color(0xFF1D4ED8) : const Color(0xFF475569),
        ),
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}k';
    }
    return number.toString();
  }
}

class GitHubLogoPainter extends CustomPainter {
  final Color color;
  const GitHubLogoPainter({this.color = const Color(0xFF0F172A)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final w = size.width;
    final h = size.height;

    path.moveTo(w * 0.5, 0);
    path.cubicTo(w * 0.224, 0, 0, h * 0.224, 0, h * 0.5);
    path.cubicTo(0, h * 0.721, w * 0.324, h * 0.901, w * 0.373, h * 0.917);
    path.cubicTo(w * 0.398, h * 0.922, w * 0.407, h * 0.906, w * 0.407, h * 0.893);
    path.cubicTo(w * 0.407, h * 0.876, w * 0.406, h * 0.824, w * 0.406, h * 0.763);
    path.cubicTo(w * 0.267, h * 0.793, w * 0.238, h * 0.703, w * 0.238, h * 0.703);
    path.cubicTo(w * 0.215, h * 0.645, w * 0.183, h * 0.629, w * 0.183, h * 0.629);
    path.cubicTo(w * 0.138, h * 0.598, w * 0.186, h * 0.599, w * 0.186, h * 0.599);
    path.cubicTo(w * 0.236, h * 0.602, w * 0.262, h * 0.65, w * 0.262, h * 0.65);
    path.cubicTo(w * 0.306, h * 0.726, w * 0.378, h * 0.704, w * 0.406, h * 0.691);
    path.cubicTo(w * 0.411, h * 0.659, w * 0.424, h * 0.637, w * 0.438, h * 0.625);
    path.cubicTo(w * 0.327, h * 0.612, w * 0.21, h * 0.569, w * 0.21, h * 0.377);
    path.cubicTo(w * 0.21, h * 0.322, w * 0.23, h * 0.278, w * 0.262, h * 0.243);
    path.cubicTo(w * 0.257, h * 0.23, w * 0.239, h * 0.179, w * 0.267, h * 0.111);
    path.cubicTo(w * 0.267, h * 0.111, w * 0.309, h * 0.098, w * 0.405, h * 0.163);
    path.cubicTo(w * 0.445, h * 0.152, w * 0.488, h * 0.146, w * 0.5, h * 0.146);
    path.cubicTo(w * 0.512, h * 0.146, w * 0.555, h * 0.152, w * 0.595, h * 0.163);
    path.cubicTo(w * 0.691, h * 0.098, w * 0.733, h * 0.111, w * 0.733, h * 0.111);
    path.cubicTo(w * 0.761, h * 0.179, w * 0.743, h * 0.23, w * 0.738, h * 0.243);
    path.cubicTo(w * 0.77, h * 0.278, w * 0.79, h * 0.322, w * 0.79, h * 0.377);
    path.cubicTo(w * 0.79, h * 0.57, w * 0.672, h * 0.612, w * 0.561, h * 0.624);
    path.cubicTo(w * 0.579, h * 0.64, w * 0.594, h * 0.67, w * 0.594, h * 0.717);
    path.cubicTo(w * 0.594, h * 0.784, w * 0.593, h * 0.838, w * 0.593, h * 0.855);
    path.cubicTo(w * 0.593, h * 0.868, w * 0.602, h * 0.884, w * 0.628, h * 0.879);
    path.cubicTo(w * 0.767, h * 0.833, w * 0.866, h * 0.703, w * 0.866, h * 0.547);
    path.cubicTo(w * 0.866, h * 0.245, w * 0.702, 0, w * 0.5, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
