import 'package:flutter/material.dart';

/// Metadata for resolving an Indian bank name (or IFSC prefix) to its
/// official logo asset in `assets/bank_logos/<code>.png`.
class BankLogoInfo {
  final String key;
  final String shortCode;
  final Color bgColor;
  final Color textColor;
  final String? assetPath;

  const BankLogoInfo({
    required this.key,
    required this.shortCode,
    required this.bgColor,
    this.textColor = Colors.white,
    this.assetPath,
  });
}

class _BankMatcher {
  final String code;
  final List<String> keywords;
  const _BankMatcher(this.code, this.keywords);
}

class BankLogo extends StatelessWidget {
  final String bankName;
  final double size;
  final double borderRadius;

  const BankLogo({
    super.key,
    required this.bankName,
    this.size = 40,
    this.borderRadius = 11,
  });

  /// Complete ordered matcher table mapped from `praveenpuglia/indian-banks`
  /// `data/banks.json` IFSC 4-letter codes -> real official `symbol.png` assets.
  static const List<_BankMatcher> _matchers = [
    // Most popular retail card & banking issuers first (avoid substring collisions)
    _BankMatcher('hdfc', ['hdfc']),
    _BankMatcher('sbin', ['sbi', 'state bank']),
    _BankMatcher('icic', ['icici', 'icic']),
    _BankMatcher('utib', ['axis', 'utib']),
    _BankMatcher('kkbk', ['kotak', 'kkbk']),
    _BankMatcher('punb', ['pnb', 'punjab national', 'punb']),
    _BankMatcher('barb', ['baroda', 'bob', 'barb']),
    _BankMatcher('cnrb', ['canara', 'cnrb']),
    _BankMatcher('ciub', ['city union', 'ciub']),
    _BankMatcher('ubin', ['union bank', 'union', 'ubin']),
    _BankMatcher('indb', ['indusind', 'indb']),
    _BankMatcher('idfb', ['idfc', 'idfb']),
    _BankMatcher('yesb', ['yes bank', 'yesb']),
    _BankMatcher('ratn', ['rbl', 'ratnakar', 'ratn']),
    _BankMatcher('fdrl', ['federal', 'fdrl']),
    _BankMatcher('hsbc', ['hsbc']),
    _BankMatcher('stcb', ['sbm', 'stcb']),
    _BankMatcher('aubl', ['au small', 'au bank', 'aubl']),
    _BankMatcher('bkid', ['bank of india', 'boi', 'bkid']),
    _BankMatcher('idib', ['indian bank', 'idib']),
    _BankMatcher('cbin', ['central bank', 'cbin']),
    _BankMatcher('ibkl', ['idbi', 'ibkl']),
    _BankMatcher('bdbl', ['bandhan', 'bdbl']),
    _BankMatcher('sibl', ['south indian', 'sibl']),
    _BankMatcher('kvbl', ['karur', 'kvbl']),
    _BankMatcher('karb', ['karnataka', 'karb']),
    _BankMatcher('scbl', ['standard chartered', 'scbl']),
    _BankMatcher('dbss', ['dbs', 'dbss']),
    _BankMatcher('citi', ['citi', 'citibank']),
    _BankMatcher('pytm', ['paytm', 'pytm']),
    _BankMatcher('airp', ['airtel', 'airp']),
    _BankMatcher('jiop', ['jio payment', 'jio', 'jiop']),
    _BankMatcher('ipos', ['india post', 'ippb', 'ipos']),
    _BankMatcher('fino', ['fino']),
    _BankMatcher('nesf', ['slice', 'nesf']),
    _BankMatcher('mahb', ['maharashtra', 'mahb']),
    _BankMatcher('ioba', ['indian overseas', 'iob', 'ioba']),
    _BankMatcher('psib', ['punjab and sind', 'punjab & sind', 'psib']),
    _BankMatcher('ucba', ['uco bank', 'uco', 'ucba']),
    _BankMatcher('esfb', ['equitas', 'esfb']),
    _BankMatcher('ujvn', ['ujjivan', 'ujvn']),
    _BankMatcher('jsfb', ['jana small', 'jana', 'jsfb']),
    _BankMatcher('sury', ['suryoday', 'sury']),
    _BankMatcher('utks', ['utkarsh', 'utks']),
    _BankMatcher('clbl', ['capital small', 'clbl']),
    _BankMatcher('unba', ['unity small', 'unba']),
    _BankMatcher('csbk', ['csb bank', 'csb', 'csbk']),
    _BankMatcher('dcbl', ['dcb bank', 'dcb', 'dcbl']),
    _BankMatcher('dlxb', ['dhanalakshmi', 'dlxb']),
    _BankMatcher('jaka', ['jammu', 'j&k', 'jaka']),
    _BankMatcher('tmbl', ['tamilnad', 'tmb', 'tmbl']),
    _BankMatcher('bofa', ['bank of america', 'bofa']),
    _BankMatcher('barc', ['barclays', 'barc']),
    _BankMatcher('deut', ['deutsche', 'deut']),
    _BankMatcher('chas', ['j.p. morgan', 'jp morgan', 'chase', 'chas']),
    _BankMatcher('bnpa', ['bnp paribas', 'bnpa']),
    _BankMatcher('anzb', ['anz', 'anzb']),
    _BankMatcher('abbl', ['ab bank', 'abbl']),
    _BankMatcher('abna', ['natwest', 'abna']),
    _BankMatcher('bbkm', ['bahrain', 'bbkm']),
    _BankMatcher('bcey', ['ceylon', 'bcey']),
    _BankMatcher('botm', ['mufg', 'botm']),
    _BankMatcher('crly', ['credit agricole', 'crédit agricole', 'crly']),
    _BankMatcher('ctcb', ['ctbc', 'ctcb']),
    _BankMatcher('ebil', ['emirates nbd', 'ebil']),
    _BankMatcher('esmf', ['esaf', 'esmf']),
    _BankMatcher('firn', ['firstrand', 'firn']),
    _BankMatcher('hvbk', ['woori', 'hvbk']),
    _BankMatcher('ibbk', ['maybank', 'ibbk']),
    _BankMatcher('ibko', ['bank of korea', 'ibko']),
    _BankMatcher('icbk', ['icbc', 'icbk']),
    _BankMatcher('kbkb', ['kookmin', 'kbkb']),
    _BankMatcher('koex', ['hana bank', 'koex']),
    _BankMatcher('mshq', ['mashreq', 'mshq']),
    _BankMatcher('nosc', ['scotiabank', 'nosc']),
    _BankMatcher('ntbl', ['nainital', 'ntbl']),
    _BankMatcher('qnba', ['qatar national', 'qnba']),
    _BankMatcher('rabo', ['rabobank', 'rabo']),
    _BankMatcher('sabr', ['sberbank', 'sabr']),
    _BankMatcher('sbld', ['sonali', 'sbld']),
    _BankMatcher('shbk', ['shinhan', 'shbk']),
    _BankMatcher('smbc', ['sumitomo', 'smbc']),
    _BankMatcher('smcb', ['shivalik', 'smcb']),
    _BankMatcher('soge', ['societe generale', 'société générale', 'soge']),
    _BankMatcher('uovb', ['united overseas', 'uob', 'uovb']),
  ];

  static BankLogoInfo resolve(String rawName) {
    final name = rawName.toLowerCase().trim();

    // Exact short-word edge case for "yes" and "au"
    if (name == 'yes') {
      return const BankLogoInfo(
        key: 'yesb',
        shortCode: 'YES',
        bgColor: Colors.white,
        assetPath: 'assets/bank_logos/yesb.png',
      );
    }
    if (name == 'au') {
      return const BankLogoInfo(
        key: 'aubl',
        shortCode: 'AU',
        bgColor: Colors.white,
        assetPath: 'assets/bank_logos/aubl.png',
      );
    }

    // Match official Indian Banks PNG assets
    for (final m in _matchers) {
      for (final kw in m.keywords) {
        if (name.contains(kw)) {
          return BankLogoInfo(
            key: m.code,
            shortCode: m.code.toUpperCase(),
            bgColor: Colors.white,
            assetPath: 'assets/bank_logos/${m.code}.png',
          );
        }
      }
    }

    // Special issuers not present in the IFSC repo
    if (name.contains('american express') || name.contains('amex')) {
      return const BankLogoInfo(
        key: 'amex',
        shortCode: 'AMEX',
        bgColor: Color(0xFF006FCF),
      );
    }
    if (name.contains('onecard') || name.contains('one card')) {
      return const BankLogoInfo(
        key: 'onecard',
        shortCode: '1',
        bgColor: Color(0xFF151518),
        textColor: Color(0xFFD4AF37),
      );
    }
    if (name.contains('jupiter')) {
      return const BankLogoInfo(
        key: 'jupiter',
        shortCode: 'J',
        bgColor: Color(0xFFEA580C),
      );
    }

    // Generic monogram fallback
    final parts = rawName
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    String initials = 'BK';
    if (parts.length == 1) {
      initials = parts.first.length >= 2
          ? parts.first.substring(0, 2).toUpperCase()
          : parts.first.toUpperCase();
    } else if (parts.length >= 2) {
      initials = (parts[0][0] + parts[1][0]).toUpperCase();
    }

    return BankLogoInfo(
      key: 'generic',
      shortCode: initials,
      bgColor: const Color(0xFF4A0E1C),
    );
  }

  /// Complete dropdown list of Indian banks & card issuers.
  static const List<String> indianBanks = [
    'HDFC',
    'SBI',
    'ICICI',
    'Axis',
    'Kotak',
    'American Express',
    'PNB',
    'Bank of Baroda',
    'Canara Bank',
    'Union Bank',
    'IndusInd Bank',
    'IDFC First Bank',
    'Yes Bank',
    'RBL Bank',
    'Federal Bank',
    'HSBC',
    'SBM Bank',
    'AU Small Finance Bank',
    'Bank of India',
    'Indian Bank',
    'Central Bank of India',
    'IDBI Bank',
    'Bandhan Bank',
    'South Indian Bank',
    'Karur Vysya Bank',
    'Karnataka Bank',
    'Bank of Maharashtra',
    'Indian Overseas Bank',
    'Punjab and Sind Bank',
    'UCO Bank',
    'Equitas Small Finance Bank',
    'Ujjivan Small Finance Bank',
    'Jana Small Finance Bank',
    'Suryoday Small Finance Bank',
    'Utkarsh Small Finance Bank',
    'City Union Bank',
    'CSB Bank',
    'DCB Bank',
    'Jammu and Kashmir Bank',
    'Tamilnad Mercantile Bank',
    'Airtel Payments Bank',
    'Jio Payments Bank',
    'India Post Payments Bank',
    'Paytm Payments Bank',
    'FINO Payments Bank',
    'Slice Small Finance Bank',
    'Standard Chartered',
    'DBS Bank',
    'Citi Bank',
    'OneCard',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    final info = resolve(bankName);

    return Container(
      width: size,
      height: size,
      padding: info.assetPath != null ? EdgeInsets.all(size * 0.11) : null,
      decoration: BoxDecoration(
        color: info.bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: info.assetPath != null
              ? Colors.black.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: info.assetPath != null
          ? Image.asset(
              info.assetPath!,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    info.shortCode,
                    style: TextStyle(
                      color: const Color(0xFF111111),
                      fontSize: size * 0.3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            )
          : Center(
              child: Padding(
                padding: EdgeInsets.all(size * 0.1),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    info.shortCode,
                    style: TextStyle(
                      color: info.textColor,
                      fontSize: size * 0.34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
