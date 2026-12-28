import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../features/cards/domain/card_model.dart';
import '../../features/ledger/domain/ledger_models.dart';
import '../../features/ledger/presentation/providers/ledger_providers.dart';
import '../../features/transactions/domain/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Represents a user-selected date window for PDF statement exports.
class StatementPeriod {
  final String label;
  final DateTime? start;
  final DateTime? end;

  const StatementPeriod({
    required this.label,
    this.start,
    this.end,
  });

  bool includes(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (start != null) {
      final s = DateTime(start!.year, start!.month, start!.day);
      if (day.isBefore(s)) return false;
    }
    if (end != null) {
      final e = DateTime(end!.year, end!.month, end!.day);
      if (day.isAfter(e)) return false;
    }
    return true;
  }

  bool isBeforeStart(DateTime date) {
    if (start == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    final s = DateTime(start!.year, start!.month, start!.day);
    return day.isBefore(s);
  }
}

class PdfStatementService {
  static String _sanitizeFileName(String raw) {
    return raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '')
        .toLowerCase();
  }

  /// Opens a sleek bottom sheet letting the user choose a time period
  /// (All Time, This Month, Last 30 Days, Last 3 Months, This Year, Custom).
  static Future<StatementPeriod?> pickPeriod(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final fmt = DateFormat('d MMM y');

    final options = [
      const StatementPeriod(label: 'All Time'),
      StatementPeriod(
        label: 'This Month (${DateFormat('MMM y').format(now)})',
        start: DateTime(now.year, now.month, 1),
        end: today,
      ),
      StatementPeriod(
        label: 'Last 30 Days',
        start: today.subtract(const Duration(days: 29)),
        end: today,
      ),
      StatementPeriod(
        label: 'Last 3 Months',
        start: DateTime(now.year, now.month - 2, 1),
        end: today,
      ),
      StatementPeriod(
        label: 'This Year (${now.year})',
        start: DateTime(now.year, 1, 1),
        end: today,
      ),
    ];

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Select Statement Period',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Choose which transactions to include in the PDF',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              ...List.generate(options.length, (i) {
                final opt = options[i];
                final rangeHint = (opt.start != null && opt.end != null)
                    ? '${fmt.format(opt.start!)} – ${fmt.format(opt.end!)}'
                    : 'Every recorded transaction';
                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const Icon(
                    Icons.date_range_rounded,
                    color: AppTheme.accentColor,
                    size: 20,
                  ),
                  title: Text(
                    opt.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    rangeHint,
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white38,
                    size: 20,
                  ),
                  onTap: () => Navigator.pop(sheetCtx, '$i'),
                );
              }),
              const Divider(color: Colors.white10, height: 10),
              ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const Icon(
                  Icons.edit_calendar_rounded,
                  color: AppTheme.primaryBright,
                  size: 20,
                ),
                title: const Text(
                  'Custom Date Range',
                  style: TextStyle(
                    color: AppTheme.primaryBright,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: const Text(
                  'Pick exact start & end dates',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.primaryBright,
                  size: 20,
                ),
                onTap: () => Navigator.pop(sheetCtx, 'custom'),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !context.mounted) return null;

    if (selected == 'custom') {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime.now(),
        initialDateRange: DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: today,
        ),
        builder: (ctx, child) => Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: Color(0xFF16161A),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        ),
      );
      if (range == null) return null;
      return StatementPeriod(
        label: '${fmt.format(range.start)} - ${fmt.format(range.end)}',
        start: range.start,
        end: range.end,
      );
    }

    return options[int.parse(selected)];
  }

  /// Exports a clean A4 PDF statement for a specific Credit or Debit Card.
  static Future<void> exportCardStatement(
    BuildContext context,
    CardModel card,
    List<TransactionModel> transactions, {
    StatementPeriod? period,
  }) async {
    final chosenPeriod = period ?? await pickPeriod(context);
    if (chosenPeriod == null) return;

    try {
      final filtered = transactions
          .where((tx) => !tx.isDeleted && chosenPeriod.includes(tx.date))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      double totalDebits = 0;
      double totalCredits = 0;
      double totalCashback = 0;
      double receivedCashback = 0;

      for (final tx in filtered) {
        if (tx.type == TransactionType.debit) {
          totalDebits += tx.amount;
        } else {
          totalCredits += tx.amount;
        }
        final cb = tx.cashbackAmount ?? 0;
        totalCashback += cb;
        if (tx.isCashbackReceived == true) {
          receivedCashback += cb;
        }
      }

      final netSpent = totalDebits - totalCredits;
      final hasCashback = card.providesCashback || totalCashback > 0;
      final isCreditWithLimit =
          card.cardType == CardType.credit && (card.creditLimit ?? 0) > 0;
      final availableCredit =
          isCreditWithLimit ? (card.creditLimit! - netSpent) : 0.0;
      final generatedOn =
          DateFormat('d MMM y, hh:mm a').format(DateTime.now());

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          header: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'VaultX',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#E11D48'),
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        '${card.cardType == CardType.credit ? 'Credit' : 'Debit'} Card Statement',
                        style: const pw.TextStyle(
                          fontSize: 11.5,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Period: ${chosenPeriod.label}',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        '${card.bankName.toUpperCase()} - ${card.subCategory.toUpperCase()}',
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Holder: ${card.holderName}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        AppFormatters.maskedCardNumber(card.cardNumber),
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(color: PdfColors.grey300, thickness: 1),
              pw.SizedBox(height: 8),
            ],
          ),
          footer: (ctx) => pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 12),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated on $generatedOn by VaultX',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
          build: (ctx) => [
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFF1F2'),
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColor.fromHex('#FECDD3')),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _pdfMetric(
                    card.cardType == CardType.debit
                        ? 'Total Debited'
                        : (netSpent < 0 ? 'Advance Paid' : 'Net Debited'),
                    AppFormatters.currencyPdf(
                      card.cardType == CardType.debit
                          ? totalDebits
                          : netSpent.abs(),
                    ),
                    color: (card.cardType == CardType.debit
                            ? totalDebits > 0
                            : netSpent > 0)
                        ? PdfColor.fromHex('#E11D48')
                        : PdfColor.fromHex('#16A34A'),
                  ),
                  _pdfMetric(
                    'Total Credited',
                    AppFormatters.currencyPdf(totalCredits),
                    color: PdfColor.fromHex('#16A34A'),
                  ),
                  if (isCreditWithLimit) ...[
                    _pdfMetric(
                      'Available Credit',
                      AppFormatters.currencyPdf(availableCredit),
                      color: availableCredit < 0
                          ? PdfColor.fromHex('#E11D48')
                          : PdfColor.fromHex('#16A34A'),
                    ),
                    _pdfMetric(
                      'Total Limit',
                      AppFormatters.currencyPdf(card.creditLimit!, decimals: 0),
                    ),
                  ],
                ],
              ),
            ),
            if (hasCashback) ...[
              pw.SizedBox(height: 8),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F0FDF4'),
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColor.fromHex('#BBF7D0')),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Cashback Earned: ${AppFormatters.currencyPdf(totalCashback)}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#15803D'),
                      ),
                    ),
                    pw.Text(
                      'Received: ${AppFormatters.currencyPdf(receivedCashback)}   |   Pending: ${AppFormatters.currencyPdf(totalCashback - receivedCashback)}',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColors.grey800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            pw.SizedBox(height: 16),
            pw.Text(
              'Transactions (${filtered.length})',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            if (filtered.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                alignment: pw.Alignment.center,
                child: pw.Text(
                  'No transactions recorded in this period.',
                  style: const pw.TextStyle(color: PdfColors.grey600),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#18181B'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 9.5),
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.grey200),
                  ),
                ),
                cellPadding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                headers: hasCashback
                    ? ['Date', 'Note', 'Type', 'Amount', 'Cashback']
                    : ['Date', 'Note', 'Type', 'Amount'],
                columnWidths: hasCashback
                    ? {
                        0: const pw.FlexColumnWidth(1.8),
                        1: const pw.FlexColumnWidth(3.4),
                        2: const pw.FlexColumnWidth(1.2),
                        3: const pw.FlexColumnWidth(1.9),
                        4: const pw.FlexColumnWidth(2.0),
                      }
                    : {
                        0: const pw.FlexColumnWidth(2.0),
                        1: const pw.FlexColumnWidth(4.5),
                        2: const pw.FlexColumnWidth(1.4),
                        3: const pw.FlexColumnWidth(2.1),
                      },
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  if (hasCashback) 4: pw.Alignment.centerRight,
                },
                data: filtered.map((tx) {
                  final isCredit = tx.type == TransactionType.credit;
                  final sign = isCredit ? '+' : '-';
                  final cb = tx.cashbackAmount ?? 0;
                  final cbLabel = cb > 0
                      ? '${AppFormatters.currencyPdf(cb)} (${tx.isCashbackReceived == true ? 'Got' : 'Pending'})'
                      : '-';
                  return [
                    DateFormat('d MMM y').format(tx.date),
                    tx.note,
                    isCredit ? 'CREDIT' : 'DEBIT',
                    '$sign${AppFormatters.currencyPdf(tx.amount)}',
                    if (hasCashback) cbLabel,
                  ];
                }).toList(),
              ),
          ],
        ),
      );

      final dir = await getTemporaryDirectory();
      final name = _sanitizeFileName(
          '${card.bankName}_${card.holderName}_${card.last4Digits}');
      final file = File('${dir.path}/${name}_statement.pdf');
      await file.writeAsBytes(await pdf.save());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              '${card.bankName} Card Statement (${card.holderName}) - ${chosenPeriod.label}',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF export failed: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Exports a clean A4 OkCredit-style PDF statement for a Ledger Customer,
  /// with accurate Opening Balance when filtered by date range.
  static Future<void> exportLedgerStatement(
    BuildContext context,
    LedgerCustomerModel customer,
    List<LedgerTransactionModel> transactions, {
    StatementPeriod? period,
  }) async {
    final chosenPeriod = period ?? await pickPeriod(context);
    if (chosenPeriod == null) return;

    try {
      // Compute opening balance for any active entries strictly before chosen start date
      double openingBalance = 0;
      for (final tx in transactions.where((e) => !e.isDeleted)) {
        if (chosenPeriod.isBeforeStart(tx.date)) {
          openingBalance +=
              tx.type == LedgerTransactionType.gave ? tx.amount : -tx.amount;
        }
      }

      // Compute full running balances chronologically, then keep active entries in period
      final allEntries = computeRunningBalances(transactions);
      final entries = allEntries
          .where((entry) =>
              !entry.tx.isDeleted && chosenPeriod.includes(entry.tx.date))
          .toList();

      double totalGave = 0;
      double totalGot = 0;
      for (final entry in entries) {
        if (entry.tx.type == LedgerTransactionType.gave) {
          totalGave += entry.tx.amount;
        } else {
          totalGot += entry.tx.amount;
        }
      }

      final closingBalance = openingBalance + totalGave - totalGot;
      final isDue = closingBalance > 0.005;
      final isAdvance = closingBalance < -0.005;
      final generatedOn =
          DateFormat('d MMM y, hh:mm a').format(DateTime.now());

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          header: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'VaultX',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#E11D48'),
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Ledger Account Statement',
                        style: const pw.TextStyle(
                          fontSize: 11.5,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Period: ${chosenPeriod.label}',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        customer.name,
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if ((customer.phone ?? '').isNotEmpty)
                        pw.Text(
                          'Phone: ${customer.phone}',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      if ((customer.note ?? '').isNotEmpty)
                        pw.Text(
                          customer.note!,
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: PdfColors.grey600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(color: PdfColors.grey300, thickness: 1),
              pw.SizedBox(height: 8),
            ],
          ),
          footer: (ctx) => pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 12),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated on $generatedOn by VaultX',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
          build: (ctx) => [
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: isDue
                    ? PdfColor.fromHex('#FFF1F2')
                    : (isAdvance
                        ? PdfColor.fromHex('#F0FDF4')
                        : PdfColor.fromHex('#F3F4F6')),
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(
                  color: isDue
                      ? PdfColor.fromHex('#FECDD3')
                      : (isAdvance
                          ? PdfColor.fromHex('#BBF7D0')
                          : PdfColors.grey300),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _pdfMetric(
                    isDue
                        ? 'Closing Due'
                        : (isAdvance ? 'Closing Advance' : 'Account Status'),
                    isDue || isAdvance
                        ? AppFormatters.currencyPdf(closingBalance.abs())
                        : 'Settled',
                    color: isDue
                        ? PdfColor.fromHex('#E11D48')
                        : (isAdvance
                            ? PdfColor.fromHex('#16A34A')
                            : PdfColors.grey800),
                  ),
                  if (chosenPeriod.start != null)
                    _pdfMetric(
                      'Opening Bal',
                      openingBalance.abs() < 0.005
                          ? 'Rs. 0'
                          : '${AppFormatters.currencyPdf(openingBalance.abs())} ${openingBalance > 0 ? 'Due' : 'Adv'}',
                    ),
                  _pdfMetric(
                    'Total Gave',
                    AppFormatters.currencyPdf(totalGave),
                    color: PdfColor.fromHex('#E11D48'),
                  ),
                  _pdfMetric(
                    'Total Got',
                    AppFormatters.currencyPdf(totalGot),
                    color: PdfColor.fromHex('#16A34A'),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Ledger Entries (${entries.length})',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            if (entries.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                alignment: pw.Alignment.center,
                child: pw.Text(
                  'No ledger entries recorded in this period.',
                  style: const pw.TextStyle(color: PdfColors.grey600),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#18181B'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 9.5),
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.grey200),
                  ),
                ),
                cellPadding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                headers: [
                  'Date',
                  'Note / Details',
                  'You Gave',
                  'You Got',
                  'Balance',
                ],
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.8),
                  1: const pw.FlexColumnWidth(3.3),
                  2: const pw.FlexColumnWidth(1.6),
                  3: const pw.FlexColumnWidth(1.6),
                  4: const pw.FlexColumnWidth(2.0),
                },
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.centerRight,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.centerRight,
                },
                data: entries.map((entry) {
                  final tx = entry.tx;
                  final isGave = tx.type == LedgerTransactionType.gave;
                  final rb = entry.runningBalance;
                  final rbText = rb > 0.005
                      ? '${AppFormatters.currencyPdf(rb)} Due'
                      : (rb < -0.005
                          ? '${AppFormatters.currencyPdf(rb.abs())} Adv'
                          : 'Settled');
                  final note = tx.note.isEmpty
                      ? (isGave ? 'You Gave' : 'You Got')
                      : tx.note;
                  return [
                    DateFormat('d MMM y').format(tx.date),
                    note,
                    isGave ? AppFormatters.currencyPdf(tx.amount) : '-',
                    !isGave ? AppFormatters.currencyPdf(tx.amount) : '-',
                    rbText,
                  ];
                }).toList(),
              ),
          ],
        ),
      );

      final dir = await getTemporaryDirectory();
      final name = _sanitizeFileName(customer.name);
      final file = File('${dir.path}/ledger_${name}_statement.pdf');
      await file.writeAsBytes(await pdf.save());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Ledger Statement - ${customer.name} (${chosenPeriod.label})',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF export failed: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  static pw.Widget _pdfMetric(
    String label,
    String value, {
    PdfColor color = PdfColors.black,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
