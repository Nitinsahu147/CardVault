import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../banks/presentation/bank_accounts_screen.dart';
import '../cards/domain/card_model.dart';
import '../cards/presentation/card_stack_screen.dart';
import '../earnings/presentation/earnings_screen.dart';
import '../ledger/presentation/ledger_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  late final PageController _pageController;

  static const List<Widget> _screens = [
    CardStackScreen(key: ValueKey('credit_cards'), cardType: CardType.credit),
    CardStackScreen(key: ValueKey('debit_cards'), cardType: CardType.debit),
    BankAccountsScreen(key: ValueKey('bank_accounts')),
    LedgerScreen(key: ValueKey('ledger')),
    EarningsScreen(key: ValueKey('earnings')),
  ];

  static const List<_NavItemData> _navItems = [
    _NavItemData(
      label: 'Credit',
      icon: Icons.credit_card_outlined,
      activeIcon: Icons.credit_card_rounded,
    ),
    _NavItemData(
      label: 'Debit',
      icon: Icons.payment_outlined,
      activeIcon: Icons.payment_rounded,
    ),
    _NavItemData(
      label: 'Banks',
      icon: Icons.account_balance_outlined,
      activeIcon: Icons.account_balance_rounded,
    ),
    _NavItemData(
      label: 'Ledger',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    _NavItemData(
      label: 'Earnings',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (index == _selectedIndex) return;
    FocusScope.of(context).unfocus();
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      extendBody: true,
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          FocusScope.of(context).unfocus();
          setState(() => _selectedIndex = index);
        },
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF141417).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.11),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(_navItems.length, (i) {
                  final item = _navItems[i];
                  final selected = i == _selectedIndex;
                  return Expanded(
                    child: _FloatingNavTab(
                      item: item,
                      selected: selected,
                      onTap: () => _onTabSelected(i),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class _FloatingNavTab extends StatelessWidget {
  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  const _FloatingNavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: selected
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.transparent,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.activeIcon : item.icon,
              size: 21,
              color: selected ? AppTheme.primaryBright : Colors.white54,
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppTheme.primaryBright : Colors.white54,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
