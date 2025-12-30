import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/translation_service.dart';
import 'services/api_service.dart';
import 'services/theme_service.dart';

class SettingsPage extends StatefulWidget {
  final ApiService apiService;
  final VoidCallback onLogout;
  // final Function(bool) onThemeChanged; // Removed as we use service now
  // final bool isDarkMode; // Removed
  final ThemeService themeService; // Added
  final List<dynamic> allTasks;

  const SettingsPage({
    super.key,
    required this.apiService,
    required this.onLogout,
    // required this.onThemeChanged,
    // required this.isDarkMode,
    required this.themeService,
    required this.allTasks,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _userEmail;
  Map<String, dynamic>? _userStats;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetchGamificationStats();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userEmail = prefs.getString('user_email') ?? "Guest User";
    });
  }

  Future<void> _fetchGamificationStats() async {
    final stats = await widget.apiService.fetchStats();
    if (mounted) {
      setState(() {
        _userStats = stats;
        _loadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          TranslationService.get('settings_title'),
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        children: [
          _buildGamificationProfileCard(),
          const SizedBox(height: 32),
          _buildGamificationBadges(),
          const SizedBox(height: 32),

          Text(
            "PREFERENCES",
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),

          // SETTINGS TILES
          _buildThemeSelector(),
          const SizedBox(height: 16),
          _buildSettingsTile(
            context,
            title: TranslationService.get('language'),
            subtitle: TranslationService.currentLanguage.value.toUpperCase(),
            icon: Icons.language_rounded,
            color: Colors.blueAccent,
            onTap: () => _showLanguageDialog(context),
          ),

          const SizedBox(height: 32),
          Text(
            "ACCOUNT",
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),

          _buildSettingsTile(
            context,
            title: TranslationService.get('logout'),
            icon: Icons.logout_rounded,
            color: Colors.redAccent,
            textColor: Colors.redAccent,
            onTap: () => _confirmLogout(context),
          ),
          const SizedBox(height: 40),
          Center(
            child: Text(
              "v1.3.0 • VoiceTask AI",
              style: GoogleFonts.inter(color: Colors.grey, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            "THEME",
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: widget.themeService.themes.map((theme) {
              final isSelected =
                  widget.themeService.currentTheme.id == theme.id;
              return GestureDetector(
                onTap: () => widget.themeService.setTheme(theme.id),
                child: Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: theme.previewColor,
                    borderRadius: BorderRadius.circular(16),
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).primaryColor,
                            width: 3,
                          )
                        : Border.all(color: Colors.transparent, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isSelected
                        ? Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            theme.name,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              shadows: [
                                Shadow(color: Colors.black45, blurRadius: 2),
                              ],
                            ),
                          ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildGamificationProfileCard() {
    final streak = _userStats?['streak_days'] ?? 0;
    final completed = _userStats?['completed_tasks'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A11CB).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white24,
                  child: Text(
                    _userEmail != null && _userEmail!.isNotEmpty
                        ? _userEmail![0].toUpperCase()
                        : "G",
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _userEmail ?? "Loading...",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Level ${1 + (completed / 10).floor()} User", // Simple Level logic
                      style: GoogleFonts.inter(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // GAMIFICATION STATS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                "Streak Days",
                "$streak",
                Icons.local_fire_department,
                Colors.orangeAccent,
              ),
              Container(width: 1, height: 30, color: Colors.white24),
              _buildStatItem(
                "Completed",
                "$completed",
                Icons.check_circle_outline,
                Colors.greenAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 10, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildGamificationBadges() {
    if (_loadingStats) return const Center(child: CircularProgressIndicator());
    final badges = (_userStats?['badges'] as List<dynamic>?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
          child: Text(
            "ACHIEVEMENTS",
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: badges.isEmpty
              ? Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.emoji_events_outlined,
                        size: 40,
                        color: Colors.grey.withOpacity(0.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Complete tasks to earn badges!",
                        style: GoogleFonts.inter(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: badges.map((b) => _buildBadgeItem(b)).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildBadgeItem(dynamic badge) {
    IconData iconData = Icons.star;
    Color color = Colors.amber;

    if (badge['icon'] == 'fire') {
      iconData = Icons.local_fire_department;
      color = Colors.orange;
    } else if (badge['icon'] == 'trophy') {
      iconData = Icons.emoji_events;
      color = Colors.yellow;
    } else if (badge['icon'] == 'crown') {
      iconData = Icons.workspace_premium;
      color = Colors.purpleAccent;
    }

    return Tooltip(
      message: badge['description'] ?? "",
      triggerMode: TooltipTriggerMode.tap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.5), width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.2),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(iconData, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            badge['name'] ?? 'Badge',
            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required String title,
    String? subtitle,
    required IconData icon,
    required Color color,
    Widget? trailing,
    VoidCallback? onTap,
    Color? textColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            color: textColor ?? Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: GoogleFonts.inter(color: Colors.grey, fontSize: 12),
              )
            : null,
        trailing:
            trailing ??
            (onTap != null
                ? const Icon(Icons.chevron_right_rounded, color: Colors.grey)
                : null),
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          TranslationService.get('language'),
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _langItem(ctx, "English 🇺🇸", 'en'),
            _langItem(ctx, "Français 🇫🇷", 'fr'),
            _langItem(ctx, "العربية 🇸🇦", 'ar'),
            _langItem(ctx, "Español 🇪🇸", 'es'),
            _langItem(ctx, "Deutsch 🇩🇪", 'de'),
          ],
        ),
      ),
    );
  }

  Widget _langItem(BuildContext ctx, String label, String code) {
    return ListTile(
      title: Text(label, style: GoogleFonts.inter()),
      onTap: () {
        TranslationService.switchLanguage(code);
        Navigator.pop(ctx);
        setState(() {});
      },
      trailing: TranslationService.currentLanguage.value == code
          ? const Icon(Icons.check_circle, color: Colors.blueAccent)
          : null,
    );
  }

  void _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Out"),
        content: const Text("Are you sure you want to log out?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              TranslationService.get('cancel'),
              style: GoogleFonts.inter(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              TranslationService.get('logout'),
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onLogout();
  }
}
