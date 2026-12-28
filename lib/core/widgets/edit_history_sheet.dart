import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Shows a sleek obsidian-crimson bottom sheet with current vs previous
/// snapshots of an edited Card or Ledger transaction.
void showTransactionEditHistorySheet({
  required BuildContext context,
  required String title,
  required Map<String, dynamic> currentSnapshot,
  required String? editHistoryJson,
  String? extraFieldLabel,
  String? extraFieldKey,
}) {
  final List<Map<String, dynamic>> history = [];
  if (editHistoryJson != null && editHistoryJson.isNotEmpty) {
    try {
      final decoded = jsonDecode(editHistoryJson);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            history.add(item);
          } else if (item is Map) {
            history.add(Map<String, dynamic>.from(item));
          }
        }
      }
    } catch (_) {}
  }

  // Newest edit first
  final reversedHistory = history.reversed.toList();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF141418),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.history_rounded,
                    color: AppTheme.accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${reversedHistory.length} ${reversedHistory.length == 1 ? 'edit' : 'edits'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 14),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _VersionCard(
                      label: 'CURRENT VERSION',
                      accentColor: AppTheme.mintBright,
                      snapshot: currentSnapshot,
                      extraFieldLabel: extraFieldLabel,
                      extraFieldKey: extraFieldKey,
                    ),
                    if (reversedHistory.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(4, 14, 4, 8),
                        child: Text(
                          'PREVIOUS VERSIONS',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                      ...List.generate(reversedHistory.length, (i) {
                        final snap = reversedHistory[i];
                        final editedAt = snap['editedAt'] != null
                            ? DateTime.tryParse(snap['editedAt'].toString())
                            : null;
                        final timeLabel = editedAt != null
                            ? 'Before edit • ${DateFormat('d MMM y, hh:mm a').format(editedAt)}'
                            : 'Previous version ${reversedHistory.length - i}';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _VersionCard(
                            label: timeLabel,
                            accentColor: AppTheme.warningColor,
                            snapshot: snap,
                            extraFieldLabel: extraFieldLabel,
                            extraFieldKey: extraFieldKey,
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VersionCard extends StatelessWidget {
  final String label;
  final Color accentColor;
  final Map<String, dynamic> snapshot;
  final String? extraFieldLabel;
  final String? extraFieldKey;

  const _VersionCard({
    required this.label,
    required this.accentColor,
    required this.snapshot,
    this.extraFieldLabel,
    this.extraFieldKey,
  });

  @override
  Widget build(BuildContext context) {
    final amount = (snapshot['amount'] as num?)?.toDouble() ?? 0;
    final note = (snapshot['note'] as String?) ?? '';
    final typeLabel = (snapshot['type'] as String?) ?? '';
    final dateIso = snapshot['date'] as String?;
    final date = dateIso != null ? DateTime.tryParse(dateIso) : null;
    final extraVal = extraFieldKey != null
        ? (snapshot[extraFieldKey] as num?)?.toDouble()
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accentColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  note.isEmpty ? '(No note)' : note,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormatters.currency(amount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              if (typeLabel.isNotEmpty)
                Text(
                  'Type: $typeLabel',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              if (date != null)
                Text(
                  'Date: ${DateFormat('d MMM y').format(date)}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              if (extraFieldLabel != null && (extraVal ?? 0) > 0)
                Text(
                  '$extraFieldLabel: ${AppFormatters.currency(extraVal!)}',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Appends a snapshot map to an existing JSON-encoded edit history list.
String appendEditHistory(
  String? existingJson,
  Map<String, dynamic> previousSnapshot,
) {
  final List<Map<String, dynamic>> history = [];
  if (existingJson != null && existingJson.isNotEmpty) {
    try {
      final decoded = jsonDecode(existingJson);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map) {
            history.add(Map<String, dynamic>.from(item));
          }
        }
      }
    } catch (_) {}
  }
  history.add(previousSnapshot);
  return jsonEncode(history);
}

int countEditHistory(String? existingJson) {
  if (existingJson == null || existingJson.isEmpty) return 0;
  try {
    final decoded = jsonDecode(existingJson);
    return decoded is List ? decoded.length : 0;
  } catch (_) {
    return 0;
  }
}
