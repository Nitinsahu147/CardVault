import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bank_logo.dart';
import '../data/bank_account_repository.dart';
import '../domain/bank_account_model.dart';

class AddBankAccountScreen extends ConsumerStatefulWidget {
  final BankAccountModel? accountToEdit;

  const AddBankAccountScreen({super.key, this.accountToEdit});

  @override
  ConsumerState<AddBankAccountScreen> createState() =>
      _AddBankAccountScreenState();
}

class _AddBankAccountScreenState extends ConsumerState<AddBankAccountScreen> {
  static const _banks = BankLogo.indianBanks;

  static const _colorOptions = [
    [Color(0xFF1A2980), Color(0xFF26D0CE)],
    [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
    [Color(0xFF11998E), Color(0xFF38EF7D)],
    [Color(0xFF2C3E50), Color(0xFF4CA1AF)],
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankNameController;
  late final TextEditingController _holderNameController;
  late final TextEditingController _accountNumberController;
  late final TextEditingController _ifscController;
  late final TextEditingController _netBankingIdController;
  late final TextEditingController _netBankingPasswordController;
  late final TextEditingController _branchController;
  late final TextEditingController _notesController;

  String? _selectedBankDropdown;
  int _selectedColorIndex = 0;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final acc = widget.accountToEdit;
    _bankNameController = TextEditingController(text: acc?.bankName ?? '');
    _holderNameController = TextEditingController(text: acc?.holderName ?? '');
    _accountNumberController =
        TextEditingController(text: acc?.accountNumber ?? '');
    _ifscController = TextEditingController(text: acc?.ifscCode ?? '');
    _netBankingIdController =
        TextEditingController(text: acc?.netBankingId ?? '');
    _netBankingPasswordController =
        TextEditingController(text: acc?.netBankingPassword ?? '');
    _branchController = TextEditingController(text: acc?.branchName ?? '');
    _notesController = TextEditingController(text: acc?.notes ?? '');
    _selectedColorIndex = acc?.colorIndex ?? 0;

    if (acc != null) {
      _selectedBankDropdown =
          _banks.contains(acc.bankName) ? acc.bankName : 'Other';
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _holderNameController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _netBankingIdController.dispose();
    _netBankingPasswordController.dispose();
    _branchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.accountToEdit;
    final model = BankAccountModel(
      id: existing?.id,
      bankName: _bankNameController.text.trim(),
      holderName: _holderNameController.text.trim(),
      accountNumber: _accountNumberController.text.trim(),
      ifscCode: _ifscController.text.trim().toUpperCase(),
      netBankingId: _netBankingIdController.text.trim(),
      netBankingPassword: _netBankingPasswordController.text.trim(),
      branchName: _branchController.text.trim().isEmpty
          ? null
          : _branchController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      colorIndex: _selectedColorIndex,
      createdAt: existing?.createdAt,
    );

    final repo = ref.read(bankAccountRepositoryProvider);
    if (existing == null) {
      await repo.addBankAccount(model);
    } else {
      await repo.updateBankAccount(model);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.accountToEdit != null;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Bank Account' : 'Add Bank Account'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Color selector
              const Text(
                'Card Theme',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(_colorOptions.length, (i) {
                  final selected = i == _selectedColorIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => _selectedColorIndex = i),
                      child: Container(
                        width: 44,
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(colors: _colorOptions[i]),
                          border: Border.all(
                            color: selected ? Colors.white : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                initialValue: _selectedBankDropdown,
                isExpanded: true,
                items: _banks
                    .map(
                      (b) => DropdownMenuItem(
                        value: b,
                        child: Row(
                          children: [
                            if (b != 'Other') ...[
                              BankLogo(bankName: b, size: 26, borderRadius: 7),
                              const SizedBox(width: 10),
                            ] else ...[
                              const Icon(Icons.edit, size: 20),
                              const SizedBox(width: 14),
                            ],
                            Flexible(
                              child: Text(b, overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedBankDropdown = v;
                    if (v != 'Other') {
                      _bankNameController.text = v ?? '';
                    } else {
                      _bankNameController.clear();
                    }
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Select Bank',
                  prefixIcon: Icon(Icons.account_balance),
                ),
                validator: (v) => v == null ? 'Please select a bank' : null,
              ),
              if (_selectedBankDropdown == 'Other') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bankNameController,
                  decoration: const InputDecoration(
                    labelText: 'Enter Bank Name',
                    prefixIcon: Icon(Icons.edit),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
              const SizedBox(height: 16),

              TextFormField(
                controller: _holderNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Account Holder Name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Account Number',
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: (v) => (v == null || v.trim().length < 6)
                    ? 'Enter a valid account number'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _ifscController,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  UpperCaseTextFormatter(),
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                  LengthLimitingTextInputFormatter(11),
                ],
                decoration: const InputDecoration(
                  labelText: 'IFSC Code',
                  hintText: 'e.g. HDFC0001234',
                  prefixIcon: Icon(Icons.qr_code),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'IFSC Code is required'
                    : null,
              ),
              const SizedBox(height: 22),

              const Text(
                'NET BANKING (OPTIONAL)',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _netBankingIdController,
                decoration: const InputDecoration(
                  labelText: 'Net Banking User ID / Customer ID',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _netBankingPasswordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Net Banking Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              TextFormField(
                controller: _branchController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Branch Name (Optional)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 28),

              ElevatedButton(
                onPressed: _save,
                child: Text(isEdit ? 'Update Bank Account' : 'Save Bank Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
