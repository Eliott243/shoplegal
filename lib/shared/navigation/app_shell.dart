import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _sidebarCollapsed = false;

  static const _navItems = [
    _NavItem('Dashboard', Icons.grid_view_rounded, AppRoutes.dashboard),
    _NavItem('Clients', Icons.people_outline_rounded, AppRoutes.clients),
    _NavItem('Shopify Audit', Icons.analytics_outlined, AppRoutes.shopifyAudit),
    _NavItem('AI Assistant', Icons.auto_awesome_outlined, AppRoutes.aiAssistant),
    _NavItem('Settings', Icons.settings_outlined, AppRoutes.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final location = GoRouterState.of(context).matchedLocation;
    if (isMobile) {
      return Scaffold(
        body: widget.child,
        bottomNavigationBar: _MobileNav(location: location),
      );
    }

    final sidebarWidth = _sidebarCollapsed
        ? AppSpacing.sidebarCollapsed
        : AppSpacing.sidebarWidth;

    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: sidebarWidth,
            child: _Sidebar(
              collapsed: _sidebarCollapsed,
              location: location,
              isDark: isDark,
              onToggle: () =>
                  setState(() => _sidebarCollapsed = !_sidebarCollapsed),
            ),
          ),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.collapsed,
    required this.location,
    required this.isDark,
    required this.onToggle,
  });

  final bool collapsed;
  final String location;
  final bool isDark;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.sidebarDark : AppColors.sidebarLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(right: BorderSide(color: border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(collapsed ? AppSpacing.md : AppSpacing.lg),
            child: collapsed
                ? const _LogoMark()
                : Row(
                    children: [
                      const _LogoMark(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Freelancer OS',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Shopify',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_left, size: 18),
                        onPressed: onToggle,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
          ),
          if (collapsed)
            IconButton(
              icon: const Icon(Icons.chevron_right, size: 18),
              onPressed: onToggle,
            ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.md,
              ),
              children: _AppShellState._navItems.map((item) {
                final isActive = location == item.route ||
                    (item.route == AppRoutes.dashboard && location == '/');
                return _NavTile(
                  item: item,
                  isActive: isActive,
                  collapsed: collapsed,
                  onTap: () => context.go(item.route),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accent, Color(0xFF818CF8)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 18),
    );
  }
}

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.item,
    required this.isActive,
    required this.collapsed,
    required this.onTap,
  });

  final _NavItem item;
  final bool isActive;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg = Colors.transparent;
    if (widget.isActive) {
      bg = AppColors.accent.withValues(alpha: 0.12);
    } else if (_hovered) {
      bg = isDark
          ? Colors.white.withValues(alpha: 0.05)
          : AppColors.primary.withValues(alpha: 0.04);
    }

    final color = widget.isActive
        ? AppColors.accent
        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: widget.collapsed
                ? Icon(widget.item.icon, size: 20, color: color)
                : Row(
                    children: [
                      Icon(widget.item.icon, size: 18, color: color),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          widget.item.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                widget.isActive ? FontWeight.w500 : FontWeight.w400,
                            color: widget.isActive
                                ? AppColors.accent
                                : (isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight),
                          ),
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

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.location});

  final String location;

  static const _items = [
    (Icons.grid_view_rounded, AppRoutes.dashboard, 'Home'),
    (Icons.people_outline_rounded, AppRoutes.clients, 'Clients'),
    (Icons.analytics_outlined, AppRoutes.shopifyAudit, 'Audit'),
    (Icons.auto_awesome_outlined, AppRoutes.aiAssistant, 'AI'),
    (Icons.settings_outlined, AppRoutes.settings, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final idx = _items.indexWhere(
      (e) => location == e.$2 || (e.$2 == AppRoutes.dashboard && location == '/'),
    );
    return NavigationBar(
      selectedIndex: idx.clamp(0, _items.length - 1),
      onDestinationSelected: (i) => context.go(_items[i].$2),
      destinations: _items
          .map((e) => NavigationDestination(icon: Icon(e.$1), label: e.$3))
          .toList(),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.route);
  final String label;
  final IconData icon;
  final String route;
}
