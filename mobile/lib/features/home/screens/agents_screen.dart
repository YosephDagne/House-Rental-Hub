import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/widgets/auth_required_sheet.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/models/property.dart';
import '../../properties/screens/add_property_screen.dart';
import '../../properties/screens/property_details_screen.dart';
import '../services/agent_service.dart';

class AgentsScreen extends StatefulWidget {
  final AuthController authController;
  final PropertyController propertyController;

  const AgentsScreen({
    super.key,
    required this.authController,
    required this.propertyController,
  });

  @override
  State<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends State<AgentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final AgentDirectoryService _agentService = AgentDirectoryService();
  List<AgentDirectoryItem> _apiAgents = [];
  bool _isLoadingAgents = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAgents();
    });
  }

  Future<void> _loadAgents() async {
    setState(() => _isLoadingAgents = true);
    final res = await _agentService.getAgents(limit: 50);
    if (!mounted) return;
    setState(() {
      _isLoadingAgents = false;
      if (res.isSuccess && res.data != null) {
        _apiAgents = res.data!;
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF6F8FA);
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: bg,
      body: ListenableBuilder(
        listenable: widget.propertyController,
        builder: (context, _) {
          final allAgents = _buildAgents(widget.propertyController.properties);
          final query = _searchQuery.trim().toLowerCase();
          final filteredAgents = query.isEmpty
              ? allAgents
              : allAgents.where((agent) {
                  final specs = agent.specializations.join(' ').toLowerCase();
                  return agent.name.toLowerCase().contains(query) ||
                      agent.city.toLowerCase().contains(query) ||
                      specs.contains(query);
                }).toList();

          // Top agents sorted by listing count for the Featured section.
          final featuredAgents = List<_AgentSummary>.from(filteredAgents)
            ..sort((a, b) => b.properties.length.compareTo(a.properties.length));
          final topFeatured = featuredAgents.take(6).toList();

          return Column(
            children: [
              _FindAgentHeader(
                searchController: _searchController,
                searchQuery: _searchQuery,
                onSearchChanged: (value) => setState(() => _searchQuery = value),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    await Future.wait([
                      _loadAgents(),
                      widget.propertyController.loadProperties(refresh: true),
                    ]);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 18, bottom: 112),
                    children: [
                      if ((widget.propertyController.isLoading ||
                              _isLoadingAgents) &&
                          allAgents.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 64),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else if (allAgents.isEmpty)
                        _EmptyAgentsState(
                          isDark: isDark,
                          onListProperty: () => _openPostProperty(context),
                        )
                      else if (filteredAgents.isEmpty)
                        _NoSearchMatchesState(
                          query: _searchQuery.trim(),
                          isDark: isDark,
                          onClear: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Featured Agents',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                '${topFeatured.length} top rated',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 196,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: topFeatured.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final agent = topFeatured[index];
                              return _FeaturedAgentCard(
                                agent: agent,
                                isDark: isDark,
                                onTap: () => _openAgentSheet(context, agent),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'All Agents',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                '${filteredAgents.length} ${filteredAgents.length == 1 ? 'agent' : 'agents'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...filteredAgents.map(
                          (agent) => _AllAgentCard(
                            agent: agent,
                            isDark: isDark,
                            onTap: () => _openAgentSheet(context, agent),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_AgentSummary> _buildAgents(List<Property> properties) {
    final map = <String, _AgentBuilder>{};

    // Seed directory from dedicated /api/agents endpoint first.
    for (final a in _apiAgents) {
      final builder = map.putIfAbsent(
        a.id,
        () => _AgentBuilder(
          id: a.id,
          name: a.fullName,
          phone: a.phone,
          city: a.city,
        ),
      );
      if (a.profileImage != null && a.profileImage!.isNotEmpty) {
        builder.avatarUrl = a.profileImage!;
      }
      builder.specializations.addAll(a.specializations);
    }

    // Attach loaded property previews matching each agent.
    for (final property in properties) {
      final key = property.landlordId.isNotEmpty
          ? property.landlordId
          : '${property.landlordDisplayName}_${property.landlordPhone}';
      final builder = map.putIfAbsent(
        key,
        () => _AgentBuilder(
          id: key,
          name: property.landlordDisplayName,
          phone: property.landlordPhone,
          city: property.location.city.isNotEmpty
              ? property.location.city
              : property.location.region,
        ),
      );
      builder.properties.add(property);
      builder.specializations.add(property.propertyType.displayName);
      if (builder.avatarUrl.isEmpty && property.primaryImageUrl.isNotEmpty) {
        builder.avatarUrl = property.primaryImageUrl;
      }
    }
    return map.values.map((b) => b.build()).toList()
      ..sort((a, b) => b.properties.length.compareTo(a.properties.length));
  }

  void _openPostProperty(BuildContext context) {
    final navigator = Navigator.of(context);
    AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'Sign in to Post a Property',
      description:
          'Log in or create a free BetHome account to publish your property and appear in the Agents directory.',
      icon: Icons.add_home_work_outlined,
      onAuthenticated: () async {
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => AddPropertyScreen(
              propertyController: widget.propertyController,
              authController: widget.authController,
            ),
          ),
        );
      },
    );
  }

  void _openAgentSheet(BuildContext context, _AgentSummary agent) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AgentDetailSheet(
        agent: agent,
        authController: widget.authController,
        propertyController: widget.propertyController,
      ),
    );
  }
}

class _FindAgentHeader extends StatelessWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;

  const _FindAgentHeader({
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF145C39), Color(0xFF18824F), Color(0xFF16A36A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Find an Agent',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Connect with top real estate agents',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  style: const TextStyle(
                    color: AppColors.textPrimaryLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search by name, city, or specialization...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: onClear,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Color(0xFF64748B),
                              size: 20,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedAgentCard extends StatelessWidget {
  final _AgentSummary agent;
  final bool isDark;
  final VoidCallback onTap;

  const _FeaturedAgentCard({
    required this.agent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 152,
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (agent.avatarUrl.isNotEmpty)
              Image.network(
                agent.avatarUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    _AgentPortraitPlaceholder(name: agent.name),
              )
            else
              _AgentPortraitPlaceholder(name: agent.name),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.05),
                      Colors.black.withValues(alpha: 0.20),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFFF5A623),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    agent.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    agent.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllAgentCard extends StatelessWidget {
  final _AgentSummary agent;
  final bool isDark;
  final VoidCallback onTap;

  const _AllAgentCard({
    required this.agent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? AppColors.borderDark
                    : const Color(0xFFE8EEF3),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: agent.avatarUrl.isNotEmpty
                        ? Image.network(
                            agent.avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _AgentCircleFallback(name: agent.name),
                          )
                        : _AgentCircleFallback(name: agent.name),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              agent.city,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (agent.specializations.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          agent.specializations.take(2).join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: textSecondary.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF7F0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${agent.properties.length} ${agent.properties.length == 1 ? 'Property' : 'Properties'}',
                        style: const TextStyle(
                          color: Color(0xFF147D4B),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AgentPortraitPlaceholder extends StatelessWidget {
  final String name;
  const _AgentPortraitPlaceholder({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE7EEF2), Color(0xFFD2E2EA)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.person_rounded,
          size: 74,
          color: AppColors.navy.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}

class _AgentCircleFallback extends StatelessWidget {
  final String name;
  const _AgentCircleFallback({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'A';
    return Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyAgentsState extends StatelessWidget {
  final bool isDark;
  final VoidCallback onListProperty;

  const _EmptyAgentsState({
    required this.isDark,
    required this.onListProperty,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.borderDark : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.real_estate_agent_rounded,
                color: AppColors.primary,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Agents Listed Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Agents and property owners appear here automatically as soon as verified listings are published on BetHome Ethiopia.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onListProperty,
                icon: const Icon(Icons.add_home_work_rounded),
                label: const Text('List Your First Property'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoSearchMatchesState extends StatelessWidget {
  final String query;
  final bool isDark;
  final VoidCallback onClear;

  const _NoSearchMatchesState({
    required this.query,
    required this.isDark,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.borderDark : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 44,
              color: AppColors.textMutedLight,
            ),
            const SizedBox(height: 12),
            Text(
              'No agents match "$query"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try another name, Ethiopian city, or property specialization.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onClear,
              child: const Text('Clear Search'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgentDetailSheet extends StatelessWidget {
  final _AgentSummary agent;
  final AuthController authController;
  final PropertyController propertyController;

  const _AgentDetailSheet({
    required this.agent,
    required this.authController,
    required this.propertyController,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primarySoft,
                  backgroundImage: agent.avatarUrl.isNotEmpty
                      ? NetworkImage(agent.avatarUrl)
                      : null,
                  child: agent.avatarUrl.isEmpty
                      ? Text(
                          agent.name.isNotEmpty
                              ? agent.name[0].toUpperCase()
                              : 'A',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agent.name,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${agent.city} • ${agent.properties.length} active ${agent.properties.length == 1 ? 'listing' : 'listings'}',
                        style: TextStyle(color: textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (agent.phone.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _callPhone(agent.phone),
                      icon: const Icon(Icons.phone_outlined),
                      label: const Text('Call Agent'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: AppColors.navy),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openWhatsApp(agent.phone, agent.name),
                      icon: const Icon(Icons.chat_rounded),
                      label: const Text('WhatsApp'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            Text(
              'Published Properties',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...agent.properties.map(
              (property) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: property.primaryImageUrl.isNotEmpty
                        ? Image.network(
                            property.primaryImageUrl,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox(
                              width: 56,
                              height: 56,
                              child: Icon(Icons.home_outlined),
                            ),
                          )
                        : Container(
                            width: 56,
                            height: 56,
                            color: AppColors.primarySoft,
                            child: const Icon(
                              Icons.home_work_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                  title: Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${property.formattedRent} • ${property.location.shortLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textSecondary, fontSize: 12.5),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PropertyDetailsScreen(
                          property: property,
                          authController: authController,
                          propertyController: propertyController,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    await launchUrl(uri);
  }

  Future<void> _openWhatsApp(String phone, String name) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final msg = Uri.encodeComponent(
      'Selam $name, I saw your real estate listings on BetHome Ethiopia.',
    );
    final uri = Uri.parse('https://wa.me/$digits?text=$msg');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _AgentSummary {
  final String id;
  final String name;
  final String phone;
  final String city;
  final String avatarUrl;
  final List<Property> properties;
  final List<String> specializations;

  const _AgentSummary({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.avatarUrl,
    required this.properties,
    required this.specializations,
  });
}

class _AgentBuilder {
  final String id;
  final String name;
  final String phone;
  final String city;
  String avatarUrl = '';
  final List<Property> properties = [];
  final Set<String> specializations = {};

  _AgentBuilder({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
  });

  _AgentSummary build() => _AgentSummary(
        id: id,
        name: name,
        phone: phone,
        city: city,
        avatarUrl: avatarUrl,
        properties: properties,
        specializations: specializations.toList(),
      );
}
