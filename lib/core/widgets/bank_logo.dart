import 'package:flutter/material.dart';

/// Metadata + authentic offline vector badge for Indian banks & card issuers.
class BankLogoInfo {
  final String shortCode;
  final Color bgColor;
  final Color accentColor;
  final Color textColor;
  final String key;

  const BankLogoInfo({
    required this.key,
    required this.shortCode,
    required this.bgColor,
    required this.accentColor,
    this.textColor = Colors.white,
  });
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

  static BankLogoInfo resolve(String rawName) {
    final name = rawName.toLowerCase().trim();

    if (name.contains('hdfc')) {
      return const BankLogoInfo(
        key: 'hdfc',
        shortCode: 'HDFC',
        bgColor: Color(0xFF004C8F),
        accentColor: Color(0xFFED232A),
      );
    }
    if (name.contains('sbi') || name.contains('state bank')) {
      return const BankLogoInfo(
        key: 'sbi',
        shortCode: 'SBI',
        bgColor: Color(0xFF1A6FC4),
        accentColor: Color(0xFFFFFFFF),
      );
    }
    if (name.contains('icici')) {
      return const BankLogoInfo(
        key: 'icici',
        shortCode: 'i',
        bgColor: Color(0xFF9C1D26),
        accentColor: Color(0xFFF37E20),
      );
    }
    if (name.contains('axis')) {
      return const BankLogoInfo(
        key: 'axis',
        shortCode: 'A',
        bgColor: Color(0xFF861F41),
        accentColor: Color(0xFFFFFFFF),
      );
    }
    if (name.contains('kotak')) {
      return const BankLogoInfo(
        key: 'kotak',
        shortCode: 'K',
        bgColor: Color(0xFFED1C24),
        accentColor: Color(0xFF003874),
      );
    }
    if (name.contains('american express') || name.contains('amex')) {
      return const BankLogoInfo(
        key: 'amex',
        shortCode: 'AMEX',
        bgColor: Color(0xFF006FCF),
        accentColor: Color(0xFFFFFFFF),
      );
    }
    if (name.contains('pnb') || name.contains('punjab national')) {
      return const BankLogoInfo(
        key: 'pnb',
        shortCode: 'PNB',
        bgColor: Color(0xFFA20A3A),
        accentColor: Color(0xFFF5B800),
      );
    }
    if (name.contains('baroda') || name == 'bob') {
      return const BankLogoInfo(
        key: 'bob',
        shortCode: 'B',
        bgColor: Color(0xFFF26522),
        accentColor: Color(0xFFFFFFFF),
      );
    }
    if (name.contains('canara')) {
      return const BankLogoInfo(
        key: 'canara',
        shortCode: 'CB',
        bgColor: Color(0xFF009CDE),
        accentColor: Color(0xFFFFC20E),
      );
    }
    if (name.contains('union')) {
      return const BankLogoInfo(
        key: 'union',
        shortCode: 'UB',
        bgColor: Color(0xFFD71920),
        accentColor: Color(0xFF004F9F),
      );
    }
    if (name.contains('indusind')) {
      return const BankLogoInfo(
        key: 'indusind',
        shortCode: 'IB',
        bgColor: Color(0xFF8C1D40),
        accentColor: Color(0xFFE5A93C),
      );
    }
    if (name.contains('idfc')) {
      return const BankLogoInfo(
        key: 'idfc',
        shortCode: 'IDFC',
        bgColor: Color(0xFF9E1B32),
        accentColor: Color(0xFFFFFFFF),
      );
    }
    if (name.contains('yes bank') || name == 'yes') {
      return const BankLogoInfo(
        key: 'yes',
        shortCode: 'YES',
        bgColor: Color(0xFF005CA9),
        accentColor: Color(0xFFED1C24),
      );
    }
    if (name.contains('rbl')) {
      return const BankLogoInfo(
        key: 'rbl',
        shortCode: 'RBL',
        bgColor: Color(0xFF21409A),
        accentColor: Color(0xFFE31E24),
      );
    }
    if (name.contains('hsbc')) {
      return const BankLogoInfo(
        key: 'hsbc',
        shortCode: 'HSBC',
        bgColor: Color(0xFFFFFFFF),
        accentColor: Color(0xFFDB0011),
        textColor: Color(0xFF111111),
      );
    }
    if (name.contains('federal')) {
      return const BankLogoInfo(
        key: 'federal',
        shortCode: 'FB',
        bgColor: Color(0xFF00468C),
        accentColor: Color(0xFFFDB913),
      );
    }
    if (name.contains('sbm')) {
      return const BankLogoInfo(
        key: 'sbm',
        shortCode: 'SBM',
        bgColor: Color(0xFF0B3B6E),
        accentColor: Color(0xFFF2992E),
      );
    }
    if (name.contains('au small') || name == 'au') {
      return const BankLogoInfo(
        key: 'au',
        shortCode: 'AU',
        bgColor: Color(0xFF6B2D8B),
        accentColor: Color(0xFFF58220),
      );
    }
    if (name.contains('bank of india') || name == 'boi') {
      return const BankLogoInfo(
        key: 'boi',
        shortCode: 'BOI',
        bgColor: Color(0xFF004C97),
        accentColor: Color(0xFFF37021),
      );
    }
    if (name.contains('indian bank')) {
      return const BankLogoInfo(
        key: 'indian',
        shortCode: 'IND',
        bgColor: Color(0xFF00539F),
        accentColor: Color(0xFFFFD200),
      );
    }
    if (name.contains('central bank')) {
      return const BankLogoInfo(
        key: 'cbi',
        shortCode: 'CBI',
        bgColor: Color(0xFF0055A4),
        accentColor: Color(0xFFE31837),
      );
    }
    if (name.contains('idbi')) {
      return const BankLogoInfo(
        key: 'idbi',
        shortCode: 'IDBI',
        bgColor: Color(0xFF007A53),
        accentColor: Color(0xFFF58220),
      );
    }
    if (name.contains('bandhan')) {
      return const BankLogoInfo(
        key: 'bandhan',
        shortCode: 'BB',
        bgColor: Color(0xFF003B71),
        accentColor: Color(0xFFE31837),
      );
    }
    if (name.contains('south indian')) {
      return const BankLogoInfo(
        key: 'sib',
        shortCode: 'SIB',
        bgColor: Color(0xFFB71C1C),
        accentColor: Color(0xFFFFD54F),
      );
    }
    if (name.contains('karur')) {
      return const BankLogoInfo(
        key: 'kvb',
        shortCode: 'KVB',
        bgColor: Color(0xFF006837),
        accentColor: Color(0xFFFBB03B),
      );
    }
    if (name.contains('karnataka')) {
      return const BankLogoInfo(
        key: 'ktk',
        shortCode: 'KTK',
        bgColor: Color(0xFF6A1B9A),
        accentColor: Color(0xFFFFC107),
      );
    }
    if (name.contains('onecard') || name.contains('one card')) {
      return const BankLogoInfo(
        key: 'onecard',
        shortCode: '1',
        bgColor: Color(0xFF151518),
        accentColor: Color(0xFFD4AF37),
      );
    }
    if (name.contains('citi')) {
      return const BankLogoInfo(
        key: 'citi',
        shortCode: 'citi',
        bgColor: Color(0xFF003B70),
        accentColor: Color(0xFFEF3E42),
      );
    }
    if (name.contains('standard chartered') || name == 'sc') {
      return const BankLogoInfo(
        key: 'sc',
        shortCode: 'SC',
        bgColor: Color(0xFF0072AA),
        accentColor: Color(0xFF21AA47),
      );
    }
    if (name.contains('dbs')) {
      return const BankLogoInfo(
        key: 'dbs',
        shortCode: 'DBS',
        bgColor: Color(0xFFFF3333),
        accentColor: Color(0xFF111111),
      );
    }
    if (name.contains('paytm')) {
      return const BankLogoInfo(
        key: 'paytm',
        shortCode: 'Ptm',
        bgColor: Color(0xFF002E6E),
        accentColor: Color(0xFF00BAF2),
      );
    }
    if (name.contains('slice')) {
      return const BankLogoInfo(
        key: 'slice',
        shortCode: 'S',
        bgColor: Color(0xFF6B21A8),
        accentColor: Color(0xFFE9D5FF),
      );
    }
    if (name.contains('jupiter')) {
      return const BankLogoInfo(
        key: 'jupiter',
        shortCode: 'J',
        bgColor: Color(0xFFEA580C),
        accentColor: Color(0xFFFFFFFF),
      );
    }

    // Fallback monogram from bank name initials
    final parts = rawName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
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
      accentColor: const Color(0xFFFB7185),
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
      decoration: BoxDecoration(
        color: info.bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: info.bgColor.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _BankMarkPainter(info: info),
        child: _shouldShowText(info.key)
            ? Center(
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
              )
            : null,
      ),
    );
  }

  bool _shouldShowText(String key) {
    // Banks with custom iconic geometric logos don't need overlapping letters
    return !const {'hdfc', 'sbi', 'axis', 'hsbc', 'bob', 'yes'}.contains(key);
  }
}

class _BankMarkPainter extends CustomPainter {
  final BankLogoInfo info;

  _BankMarkPainter({required this.info});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (info.key) {
      case 'hdfc':
        // Classic HDFC red frame with blue center + white crossbars
        final pad = w * 0.16;
        final rect = Rect.fromLTWH(pad, pad, w - pad * 2, h - pad * 2);
        canvas.drawRect(rect, Paint()..color = const Color(0xFFED232A));
        final innerPad = w * 0.30;
        final inner = Rect.fromLTWH(
            innerPad, innerPad, w - innerPad * 2, h - innerPad * 2);
        canvas.drawRect(inner, Paint()..color = const Color(0xFFFFFFFF));
        final bar = w * 0.12;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w / 2, h / 2), width: bar, height: h - pad * 2),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w / 2, h / 2), width: w - pad * 2, height: bar),
          Paint()..color = Colors.white,
        );
        final core = w * 0.38;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w / 2, h / 2), width: core, height: core),
          Paint()..color = const Color(0xFF004C8F),
        );
        break;

      case 'sbi':
        // Classic SBI white keyhole circle
        canvas.drawCircle(
          Offset(w / 2, h * 0.48),
          w * 0.30,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(w / 2, h * 0.48),
          w * 0.11,
          Paint()..color = info.bgColor,
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.455, h * 0.48, w * 0.09, h * 0.34),
          Paint()..color = info.bgColor,
        );
        break;

      case 'axis':
        // Classic Axis Bank stylized A chevron
        final p = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        final path = Path()
          ..moveTo(w * 0.50, h * 0.18)
          ..lineTo(w * 0.80, h * 0.78)
          ..lineTo(w * 0.62, h * 0.78)
          ..lineTo(w * 0.50, h * 0.52)
          ..lineTo(w * 0.38, h * 0.78)
          ..lineTo(w * 0.20, h * 0.78)
          ..close();
        canvas.drawPath(path, p);
        // Burgundy cutout wedge for signature ribbon look
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.49, h * 0.50)
            ..lineTo(w * 0.56, h * 0.65)
            ..lineTo(w * 0.42, h * 0.65)
            ..close(),
          Paint()..color = info.bgColor,
        );
        break;

      case 'hsbc':
        // Iconic HSBC red hexagon/bowtie mark
        final red = Paint()..color = const Color(0xFFDB0011);
        final left = Path()
          ..moveTo(w * 0.14, h * 0.50)
          ..lineTo(w * 0.32, h * 0.28)
          ..lineTo(w * 0.32, h * 0.72)
          ..close();
        final right = Path()
          ..moveTo(w * 0.86, h * 0.50)
          ..lineTo(w * 0.68, h * 0.28)
          ..lineTo(w * 0.68, h * 0.72)
          ..close();
        final top = Path()
          ..moveTo(w * 0.32, h * 0.28)
          ..lineTo(w * 0.68, h * 0.28)
          ..lineTo(w * 0.50, h * 0.50)
          ..close();
        final bottom = Path()
          ..moveTo(w * 0.32, h * 0.72)
          ..lineTo(w * 0.68, h * 0.72)
          ..lineTo(w * 0.50, h * 0.50)
          ..close();
        canvas.drawPath(left, red);
        canvas.drawPath(right, red);
        canvas.drawPath(top, red);
        canvas.drawPath(bottom, red);
        break;

      case 'bob':
        // Bank of Baroda white sun-burst rays + bold B motif
        final linePaint = Paint()
          ..color = Colors.white
          ..strokeWidth = w * 0.09
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.48, h * 0.36), width: w * 0.40, height: h * 0.30),
          -1.6,
          3.2,
          false,
          linePaint,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.48, h * 0.62), width: w * 0.44, height: h * 0.32),
          -1.6,
          3.2,
          false,
          linePaint,
        );
        canvas.drawLine(
          Offset(w * 0.32, h * 0.22),
          Offset(w * 0.32, h * 0.78),
          linePaint,
        );
        break;

      case 'yes':
        // Yes Bank diagonal red tick swoosh
        final tickPaint = Paint()
          ..color = const Color(0xFFED1C24)
          ..strokeWidth = w * 0.14
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.24, h * 0.55)
            ..lineTo(w * 0.43, h * 0.72)
            ..lineTo(w * 0.78, h * 0.28),
          tickPaint,
        );
        break;

      default:
        // Subtle diagonal accent stripe for all other banks
        final stripe = Paint()
          ..color = info.accentColor.withValues(alpha: 0.28)
          ..style = PaintingStyle.fill;
        canvas.drawRect(
          Rect.fromLTWH(0, h * 0.78, w, h * 0.22),
          stripe,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _BankMarkPainter oldDelegate) =>
      oldDelegate.info.key != info.key;
}
