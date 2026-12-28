import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/vault_search_bar.dart';
import '../../cards/presentation/card_stack_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../data/ledger_repository.dart';
import '../domain/ledger_models.dart';
import 'customer_ledger_detail_screen.dart';
import 'providers/ledger_providers.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final customersAsync = ref.watch(ledgerCustomersProvider);
    final overall = ref.watch(ledgerOverallSummaryProvider);
    final filteredSummaries = ref.watch(filteredCustomerSummariesProvider);
    final activeFilter = ref.watch(ledgerFilterProvider);
    final query = ref.watch(ledgerSearchQueryProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    final net = overall.netBalance;
    final netLabel = net > 0.005
        ? 'Net Due'
        : (net < -0.005 ? 'Net Advance' : 'All Settled');

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF520E1D),
        glowHeight: 360,
        child: customersAsync.isLoading && !customersAsync.hasValue
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBright),
              )
            : CustomScrollView(
                key: const PageStorageKey('ledger_customers_scroll'),
                slivers: [
                  SliverToBoxAdapter(
                    child: VaultHeaderBar(
                      title: 'Ledger',
                      onSettingsTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                      },
                      rightActions: [
                        IconButton(
                          icon: const Icon(Icons.sort_rounded,
                              color: Colors.white, size: 20),
                          tooltip: 'Sort Customers',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _showSortSheet(context, ref),
                        ),
                        IconButton(
                          icon: const Icon(Icons.person_add_alt_1_rounded,
                              color: Colors.white, size: 20),
                          tooltip: 'Add Customer',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              showAddEditCustomerSheet(context, ref),
                        ),
                      ],
                    ),
                  ),

                  // Hero Net Balance
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => ref
                                .read(hideBalancesProvider.notifier)
                                .state = !hideBalances,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  netLabel,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  hideBalances
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.white54,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          SplitDecimalBalance(
                            amount: net.abs(),
                            currencyLabel: 'INR',
                            hidden: hideBalances,
                            fontSize: 38,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Total Due & Total Advance Dock
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF151519),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _summaryPill(
                                label: 'Total Due',
                                subtitle: 'You will get',
                                value: hideBalances
                                    ? '₹ ••••'
                                    : AppFormatters.currency(overall.totalDue),
                                color: AppTheme.primaryBright,
                                icon: Icons.arrow_upward_rounded,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 46,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              color: Colors.white10,
                            ),
                            Expanded(
                              child: _summaryPill(
                                label: 'Total Advance',
                                subtitle: 'Received extra',
                                value: hideBalances
                                    ? '₹ ••••'
                                    : AppFormatters.currency(
                                        overall.totalAdvance),
                                color: AppTheme.mintBright,
                                icon: Icons.arrow_downward_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Rounded Obsidian Sheet for Customers
                  SliverToBoxAdapter(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.obsidianSurface,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Customers (${overall.customerCount})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () =>
                                    showAddEditCustomerSheet(context, ref),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  child: Text(
                                    '+ Add New',
                                    style: TextStyle(
                                      color: AppTheme.accentColor,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          VaultSearchBar(
                            hintText: 'Search customers...',
                            value: query,
                            onChanged: (value) => ref
                                .read(ledgerSearchQueryProvider.notifier)
                                .state = value,
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterChip(ref, 'All', LedgerFilter.all,
                                    activeFilter == LedgerFilter.all),
                                const SizedBox(width: 8),
                                _buildFilterChip(ref, 'Due', LedgerFilter.due,
                                    activeFilter == LedgerFilter.due,
                                    activeColor: AppTheme.primaryColor),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                    ref,
                                    'Advance',
                                    LedgerFilter.advance,
                                    activeFilter == LedgerFilter.advance,
                                    activeColor: AppTheme.successColor),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                    ref,
                                    'Settled',
                                    LedgerFilter.settled,
                                    activeFilter == LedgerFilter.settled,
                                    activeColor: Colors.blueGrey),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (filteredSummaries.isNotEmpty)
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => Container(
                          color: AppTheme.obsidianSurface,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: _buildCustomerTile(
                            context,
                            ref,
                            filteredSummaries[index],
                            hideBalances,
                          ),
                        ),
                        childCount: filteredSummaries.length,
                      ),
                    ),

                  if (filteredSummaries.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Container(
                        color: AppTheme.obsidianSurface,
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 110),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 58,
                              color: Colors.white24,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              query.isEmpty && activeFilter == LedgerFilter.all
                                  ? 'No customers added yet'
                                  : 'No matching customers',
                              style: const TextStyle(color: Colors.white54),
                            ),
                            if (query.isEmpty &&
                                activeFilter == LedgerFilter.all) ...[
                              const SizedBox(height: 18),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.person_add),
                                onPressed: () =>
                                    showAddEditCustomerSheet(context, ref),
                                label: const Text('Add First Customer'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Container(
                        color: AppTheme.obsidianSurface,
                        height: 100,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _summaryPill({
    required String label,
    required String subtitle,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white38, fontSize: 10.5),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    WidgetRef ref,
    String label,
    LedgerFilter filter,
    bool selected, {
    Color activeColor = AppTheme.primaryColor,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: activeColor.withValues(alpha: 0.24),
      backgroundColor: const Color(0xFF18181D),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white60,
        fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
        fontSize: 12.5,
      ),
      side: BorderSide(
        color: selected ? activeColor : Colors.white10,
      ),
      onSelected: (_) => ref.read(ledgerFilterProvider.notifier).state = filter,
    );
  }

  Widget _buildCustomerTile(
    BuildContext context,
    WidgetRef ref,
    CustomerLedgerSummary summary,
    bool hideBalances,
  ) {
    final customer = summary.customer;
    final initials = _getInitials(customer.name);
    final balanceColor = summary.isDue
        ? AppTheme.primaryBright
        : (summary.isAdvance ? AppTheme.mintBright : Colors.white54);

    final subtitleText = summary.lastNote != null
        ? summary.lastNote!
        : ((customer.phone ?? '').isNotEmpty
            ? customer.phone!
            : 'No entries yet');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CustomerLedgerDetailScreen(customer: customer),
            ),
          );
        },
        onLongPress: () => _showCustomerOptions(context, ref, customer),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: balanceColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: balanceColor.withValues(alpha: 0.25),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: TextStyle(
                    color: balanceColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subtitleText,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (summary.lastDate != null) ...[
                          const Text(
                            ' • ',
                            style:
                                TextStyle(color: Colors.white24, fontSize: 12),
                          ),
                          Text(
                            DateFormat('d MMM').format(summary.lastDate!),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hideBalances
                        ? '₹ •••'
                        : (summary.isSettled
                            ? '₹0'
                            : AppFormatters.currency(summary.netBalance.abs())),
                    style: TextStyle(
                      color: balanceColor,
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summary.isDue
                        ? 'Due'
                        : (summary.isAdvance ? 'Advance' : 'Settled'),
                    style: TextStyle(
                      color: balanceColor.withValues(alpha: 0.78),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  void _showCustomerOptions(
    BuildContext context,
    WidgetRef ref,
    LedgerCustomerModel customer,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.white),
              title: const Text(
                'Edit Customer',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                showAddEditCustomerSheet(
                  context,
                  ref,
                  customerToEdit: customer,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: AppTheme.errorColor),
              title: const Text(
                'Delete Customer',
                style: TextStyle(color: AppTheme.errorColor),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text(
                      'Delete Customer?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: Text(
                      'Delete ${customer.name} and all their ledger transactions?',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: TextButton.styleFrom(
                            foregroundColor: AppTheme.errorColor),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref
                      .read(ledgerRepositoryProvider)
                      .deleteCustomer(customer.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSortSheet(BuildContext context, WidgetRef ref) {
    final current = ref.read(ledgerSortProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(
                  'Sort Customers',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _sortTile(context, ref, 'Recent Activity', LedgerSort.recent,
                  Icons.history, current),
              _sortTile(context, ref, 'Highest Due', LedgerSort.highestDue,
                  Icons.arrow_upward, current),
              _sortTile(context, ref, 'Highest Advance',
                  LedgerSort.highestAdvance, Icons.arrow_downward, current),
              _sortTile(context, ref, 'Name (A-Z)', LedgerSort.name,
                  Icons.sort_by_alpha, current),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sortTile(
    BuildContext context,
    WidgetRef ref,
    String title,
    LedgerSort sort,
    IconData icon,
    LedgerSort current,
  ) {
    final selected = sort == current;
    return ListTile(
      leading: Icon(
        icon,
        color: selected ? AppTheme.primaryBright : Colors.white54,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: selected ? AppTheme.primaryBright : Colors.white,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check_circle, color: AppTheme.primaryBright)
          : null,
      onTap: () {
        ref.read(ledgerSortProvider.notifier).state = sort;
        Navigator.pop(context);
      },
    );
  }
}

/// Shared modal sheet for adding or editing a Ledger Customer.
void showAddEditCustomerSheet(
  BuildContext context,
  WidgetRef ref, {
  LedgerCustomerModel? customerToEdit,
}) {
  final formKey = GlobalKey<FormState>();
  final nameController =
      TextEditingController(text: customerToEdit?.name ?? '');
  final phoneController =
      TextEditingController(text: customerToEdit?.phone ?? '');
  final noteController =
      TextEditingController(text: customerToEdit?.note ?? '');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF141418),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  customerToEdit == null ? 'Add Customer' : 'Edit Customer',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Customer Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (Optional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: noteController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Note (Optional)',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final model = LedgerCustomerModel(
                      id: customerToEdit?.id,
                      name: nameController.text.trim(),
                      phone: phoneController.text.trim().isEmpty
                          ? null
                          : phoneController.text.trim(),
                      note: noteController.text.trim().isEmpty
                          ? null
                          : noteController.text.trim(),
                      createdAt: customerToEdit?.createdAt,
                    );
                    final repo = ref.read(ledgerRepositoryProvider);
                    if (customerToEdit == null) {
                      await repo.addCustomer(model);
                    } else {
                      await repo.updateCustomer(model);
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  },
                  child: Text(
                    customerToEdit == null ? 'Save Customer' : 'Update Customer',
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      );
    },
  );
}
