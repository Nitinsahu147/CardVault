import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bank_logo.dart';
import '../data/card_repository.dart';
import '../domain/card_model.dart';

class AddCardScreen extends ConsumerStatefulWidget {
  final CardModel? cardToEdit;
  final CardType? initialCardType;

  const AddCardScreen({super.key, this.cardToEdit, this.initialCardType});

  @override
  ConsumerState<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends ConsumerState<AddCardScreen> {
  static const List<String> _subCategories = [
    'Amazon Pay',
    'Flipkart',
    'Privilege',
    'Amex Privilege',
    'Platinum Travel',
    'Membership Rewards',
    'SmartEarn',
    'Cashback',
    'Neo',
    'MoneyBack',
    'Coral',
    'MyZone',
    'Swiggy',
    'Tata Neu',
    'Millennia',
    'Regalia',
    'Sapphiro',
    'SimplyCLICK',
    'Myntra',
    'Paytm',
    'IndianOil',
    'BPCL',
    'HPCL',
    'Other',
  ];

  static const List<String> _cashbackSubCategories = [
    'Amazon Pay',
    'Flipkart',
    'Flipkart Axis',
    'Swiggy',
    'Swiggy HDFC',
    'Tata Neu',
    'Cashback',
    'Millennia',
    'Coral',
    'Sapphiro',
    'Neo',
    'Regalia',
  ];

  static const List<List<Color>> _cardColors = [
    [Color(0xFF5A1123), Color(0xFF1D0910)], // Crimson Metal
    [Color(0xFF27272E), Color(0xFF111114)], // Matte Obsidian
    [Color(0xFF3E1838), Color(0xFF140B18)], // Plum Velvet
    [Color(0xFF182A36), Color(0xFF0D1318)], // Midnight Slate
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankNameController;
  late final TextEditingController _subCategoryController;
  late final TextEditingController _holderNameController;
  late final TextEditingController _cardNumberController;
  late final TextEditingController _expiryDateController;
  late final TextEditingController _cvvController;
  late final TextEditingController _creditLimitController;

  String? _selectedBankDropdown;
  String? _selectedSubCategoryDropdown;
  late CardType _selectedCardType;
  late int _selectedColorIndex;
  late bool _offersCashback;

  bool get _isAmexCard {
    final bank = _bankNameController.text.toLowerCase();
    final sub = _subCategoryController.text.toLowerCase();
    final num = _cardNumberController.text.trim();
    return bank.contains('american express') ||
        bank.contains('amex') ||
        sub.contains('amex') ||
        num.startsWith('34') ||
        num.startsWith('37');
  }

  @override
  void initState() {
    super.initState();
    final card = widget.cardToEdit;
    _bankNameController = TextEditingController(text: card?.bankName ?? '');
    _subCategoryController =
        TextEditingController(text: card?.subCategory ?? '');
    _holderNameController = TextEditingController(text: card?.holderName ?? '');
    _cardNumberController = TextEditingController(text: card?.cardNumber ?? '');
    _expiryDateController = TextEditingController(text: card?.expiryDate ?? '');
    _cvvController = TextEditingController(text: card?.cvv ?? '');
    _creditLimitController =
        TextEditingController(text: card?.creditLimit?.toString() ?? '');

    if (card != null) {
      _selectedBankDropdown = BankLogo.indianBanks.contains(card.bankName)
          ? card.bankName
          : 'Other';
      _selectedSubCategoryDropdown = _subCategories.contains(card.subCategory)
          ? card.subCategory
          : 'Other';
    }

    _selectedCardType =
        card?.cardType ?? widget.initialCardType ?? CardType.credit;
    _selectedColorIndex = card?.colorIndex ?? 0;
    _offersCashback = card?.offersCashback ??
        _cashbackSubCategories.contains(card?.subCategory);
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _subCategoryController.dispose();
    _holderNameController.dispose();
    _cardNumberController.dispose();
    _expiryDateController.dispose();
    _cvvController.dispose();
    _creditLimitController.dispose();
    super.dispose();
  }

  String _previewNumber(String raw) {
    if (raw.isEmpty) {
      return _isAmexCard ? '**** ****** *****' : '**** **** **** ****';
    }
    if (raw.length == 15 || _isAmexCard) {
      final buf = StringBuffer();
      for (int i = 0; i < raw.length; i++) {
        buf.write(raw[i]);
        if (i == 3 || i == 9) {
          if (i != raw.length - 1) buf.write(' ');
        }
      }
      return buf.toString();
    }
    return raw
        .replaceAllMapped(RegExp(r'.{4}'), (m) => '${m.group(0)} ')
        .trim();
  }

  Future<void> _saveCard() async {
    if (!_formKey.currentState!.validate()) return;

    final enteredCardNumber = _cardNumberController.text.trim();

    if (widget.cardToEdit == null) {
      final existingCards = ref.read(cardRepositoryProvider).getAllCards();
      final isDuplicate =
          existingCards.any((c) => c.cardNumber == enteredCardNumber);
      if (isDuplicate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card already exists!'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        return;
      }
    }

    final card = CardModel(
      id: widget.cardToEdit?.id,
      bankName: _bankNameController.text.trim(),
      holderName: _holderNameController.text.trim(),
      cardNumber: enteredCardNumber,
      expiryDate: _expiryDateController.text.trim(),
      cvv: _cvvController.text.trim(),
      cardType: _selectedCardType,
      subCategory: _subCategoryController.text.trim(),
      colorIndex: _selectedColorIndex,
      creditLimit: double.tryParse(_creditLimitController.text.trim()),
      usageCount: widget.cardToEdit?.usageCount ?? 0,
      createdAt: widget.cardToEdit?.createdAt,
      offersCashback: _offersCashback,
    );

    await ref.read(cardRepositoryProvider).addCard(card);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final previewColors =
        _cardColors[_selectedColorIndex.abs() % _cardColors.length];
    final isAmex = _isAmexCard;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.cardToEdit == null ? 'Add New Card' : 'Edit Card'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Live Card Preview with Bank Logo
              Container(
                height: 205,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    colors: previewColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        if (_bankNameController.text.isNotEmpty) ...[
                          BankLogo(
                            bankName: _bankNameController.text,
                            size: 34,
                            borderRadius: 9,
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            _bankNameController.text.isEmpty
                                ? 'BANK NAME'
                                : _bankNameController.text.toUpperCase(),
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          _selectedCardType.name.toUpperCase(),
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _previewNumber(_cardNumberController.text),
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.white,
                          fontSize: 19,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CARD HOLDER',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 9.5,
                                ),
                              ),
                              Text(
                                _holderNameController.text.isEmpty
                                    ? 'YOUR NAME'
                                    : _holderNameController.text.toUpperCase(),
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _subCategoryController.text.isEmpty
                                  ? 'SUB-CATEGORY'
                                  : _subCategoryController.text.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _expiryDateController.text.isEmpty
                                  ? 'MM/YY'
                                  : _expiryDateController.text,
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Theme selector
              Row(
                children: List.generate(_cardColors.length, (i) {
                  final selected = i == _selectedColorIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _selectedColorIndex = i),
                      child: Container(
                        width: 44,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(colors: _cardColors[i]),
                          border: Border.all(
                            color: selected
                                ? AppTheme.primaryBright
                                : Colors.white12,
                            width: selected ? 2.2 : 1,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 15)
                            : null,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),

              // Bank Dropdown with logos
              DropdownButtonFormField<String>(
                initialValue: _selectedBankDropdown,
                isExpanded: true,
                items: BankLogo.indianBanks
                    .map(
                      (bank) => DropdownMenuItem(
                        value: bank,
                        child: Row(
                          children: [
                            if (bank != 'Other') ...[
                              BankLogo(
                                bankName: bank,
                                size: 26,
                                borderRadius: 7,
                              ),
                              const SizedBox(width: 10),
                            ] else ...[
                              const Icon(Icons.edit, size: 20),
                              const SizedBox(width: 14),
                            ],
                            Flexible(
                              child: Text(
                                bank,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bankNameController,
                  decoration: const InputDecoration(
                    labelText: 'Enter Custom Bank Name',
                    prefixIcon: Icon(Icons.edit),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
              const SizedBox(height: 16),

              // Sub Category Dropdown
              DropdownButtonFormField<String>(
                initialValue: _selectedSubCategoryDropdown,
                items: _subCategories
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedSubCategoryDropdown = v;
                    if (v != 'Other') {
                      _subCategoryController.text = v ?? '';
                      if (_cashbackSubCategories.contains(v)) {
                        _offersCashback = true;
                      }
                    } else {
                      _subCategoryController.clear();
                    }
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Card Sub-Category',
                  prefixIcon: Icon(Icons.category),
                ),
                validator: (v) => v == null ? 'Please select a category' : null,
              ),
              if (_selectedSubCategoryDropdown == 'Other') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subCategoryController,
                  decoration: const InputDecoration(
                    labelText: 'Enter Sub-Category (e.g. Platinum)',
                    prefixIcon: Icon(Icons.edit),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
              const SizedBox(height: 16),

              TextFormField(
                controller: _holderNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Card Holder Name',
                  prefixIcon: Icon(Icons.person),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Card Number: supports 15-digit American Express AND 16-digit cards!
              TextFormField(
                controller: _cardNumberController,
                decoration: InputDecoration(
                  labelText: 'Card Number',
                  prefixIcon: const Icon(Icons.credit_card),
                  helperText: isAmex
                      ? 'American Express: 15 digits accepted'
                      : 'Enter 16 digits (15 digits for Amex)',
                  helperStyle: TextStyle(
                    color: isAmex ? AppTheme.accentColor : Colors.white38,
                    fontSize: 11.5,
                  ),
                ),
                keyboardType: TextInputType.number,
                maxLength: 16,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final digits = (v ?? '').trim();
                  if (digits.isEmpty) return 'Card number required';
                  if (isAmex) {
                    if (digits.length != 15 && digits.length != 16) {
                      return 'Amex card number must be 15 digits';
                    }
                    return null;
                  }
                  if (digits.length < 15 || digits.length > 16) {
                    return 'Enter 15 (Amex) or 16 digit card number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiryDateController,
                      decoration: const InputDecoration(
                        labelText: 'Expiry (MM/YY)',
                        prefixIcon: Icon(Icons.date_range),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (v.length != 5) return 'Use MM/YY';
                        final parts = v.split('/');
                        if (parts.length != 2) return 'Invalid Date';
                        final month = int.tryParse(parts[0]);
                        final year = int.tryParse(parts[1]);
                        if (month == null || year == null) {
                          return 'Invalid Date';
                        }
                        if (month < 1 || month > 12) return 'Invalid Month';
                        final now = DateTime.now();
                        final currentYear = now.year % 100;
                        if (year < currentYear ||
                            (year == currentYear && month < now.month)) {
                          return 'Card Expired';
                        }
                        return null;
                      },
                      maxLength: 5,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                        CardExpiryInputFormatter(mask: 'MM/YY'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _cvvController,
                      decoration: InputDecoration(
                        labelText: isAmex ? 'CVV (4 digits)' : 'CVV',
                        prefixIcon: const Icon(Icons.lock),
                      ),
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<CardType>(
                initialValue: _selectedCardType,
                items: CardType.values
                    .map((e) => DropdownMenuItem(
                          value: e,
                          child: Text(e.name.toUpperCase()),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedCardType = v ?? CardType.credit),
                decoration: const InputDecoration(
                  labelText: 'Card Type',
                  prefixIcon: Icon(Icons.credit_card),
                ),
              ),

              if (_selectedCardType == CardType.credit) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _creditLimitController,
                  decoration: const InputDecoration(
                    labelText: 'Credit Limit',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
              const SizedBox(height: 14),

              CheckboxListTile(
                title: const Text(
                  'Offers Cashback?',
                  style: TextStyle(color: Colors.white, fontSize: 15.5),
                ),
                subtitle: const Text(
                  'Track cashback for every debit transaction',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _offersCashback,
                onChanged: (v) =>
                    setState(() => _offersCashback = v ?? false),
                activeColor: AppTheme.primaryColor,
                checkColor: Colors.white,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.trailing,
              ),

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveCard,
                child: Text(
                  widget.cardToEdit == null ? 'Add Card' : 'Update Card',
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class CardExpiryInputFormatter extends TextInputFormatter {
  final String mask;
  CardExpiryInputFormatter({required this.mask});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < newText.length; i++) {
      buffer.write(newText[i]);
      final nonZeroIndex = i + 1;
      if (nonZeroIndex % 2 == 0 && nonZeroIndex != newText.length) {
        buffer.write('/');
      }
    }

    final string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}
