import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';

enum SignGroup { warning, regulatory, information }

enum SignShape { triangle, giveWay, stop, prohibit, prohibitSlash, speed, noEntry, mandatory, info }

class RoadSign {
  final String id;
  final SignGroup group;
  final SignShape shape;
  final IconData? icon;
  final String? text;
  final Bi name;
  final Bi meaning;
  const RoadSign(this.id, this.group, this.shape, this.name, this.meaning, {this.icon, this.text});
}

const _red = Color(0xFFD32F2F);
const _blue = Color(0xFF1565C0);

/// Draws a road sign from simple shapes, so the app needs no image files.
class RoadSignView extends StatelessWidget {
  final RoadSign sign;
  final double size;
  const RoadSignView({super.key, required this.sign, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final s = sign;
    final iconColor = switch (s.shape) {
      SignShape.mandatory || SignShape.info || SignShape.stop => Colors.white,
      _ => Colors.black,
    };
    final iconSize = s.shape == SignShape.triangle ? size * .4 : size * .5;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SignPainter(s.shape),
        child: Align(
          alignment: s.shape == SignShape.triangle
              ? const Alignment(0, .35)
              : s.shape == SignShape.giveWay
                  ? const Alignment(0, -.35)
                  : Alignment.center,
          child: s.text != null
              ? Text(s.text!,
                  style: TextStyle(
                      color: iconColor,
                      fontWeight: FontWeight.w900,
                      fontSize: s.shape == SignShape.stop ? size * .22 : size * .34))
              : s.icon != null
                  ? Icon(s.icon, size: iconSize, color: iconColor)
                  : null,
        ),
      ),
    );
  }
}

class _SignPainter extends CustomPainter {
  final SignShape shape;
  _SignPainter(this.shape);

  @override
  void paint(Canvas canvas, Size sz) {
    final w = sz.width, h = sz.height, c = Offset(w / 2, h / 2), r = w / 2;
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .1
      ..strokeJoin = StrokeJoin.round
      ..color = _red;
    switch (shape) {
      case SignShape.triangle:
      case SignShape.giveWay:
        final up = shape == SignShape.triangle;
        final p = Path();
        final m = w * .07;
        if (up) {
          p.moveTo(w / 2, m);
          p.lineTo(w - m, h - m * 1.6);
          p.lineTo(m, h - m * 1.6);
        } else {
          p.moveTo(m, m * 1.6);
          p.lineTo(w - m, m * 1.6);
          p.lineTo(w / 2, h - m);
        }
        p.close();
        canvas.drawPath(p, fill..color = Colors.white);
        canvas.drawPath(p, stroke);
      case SignShape.stop:
        final p = Path();
        for (var i = 0; i < 8; i++) {
          final a = pi / 8 + i * pi / 4;
          final pt = c + Offset(cos(a), sin(a)) * r * .98;
          i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
        }
        p.close();
        canvas.drawPath(p, fill..color = _red);
        canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * .03
              ..color = Colors.white);
      case SignShape.prohibit:
      case SignShape.prohibitSlash:
      case SignShape.speed:
        canvas.drawCircle(c, r * .92, fill..color = Colors.white);
        canvas.drawCircle(c, r * .87, stroke);
      case SignShape.noEntry:
        canvas.drawCircle(c, r * .95, fill..color = _red);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w * .7, height: h * .18), Radius.circular(w * .03)),
            Paint()..color = Colors.white);
      case SignShape.mandatory:
        canvas.drawCircle(c, r * .95, fill..color = _blue);
      case SignShape.info:
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(w * .05, h * .05, w * .9, h * .9), Radius.circular(w * .1)),
            fill..color = _blue);
    }
  }

  @override
  bool shouldRepaint(covariant _SignPainter old) => old.shape != shape;
}

/// Draws the red slash of a prohibition sign over its symbol.
class SlashOverlay extends StatelessWidget {
  final double size;
  const SlashOverlay({super.key, required this.size});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(size: Size(size, size), painter: _SlashPainter()),
      );
}

class _SlashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = _red
      ..strokeWidth = s.width * .09;
    canvas.drawLine(Offset(s.width * .2, s.height * .2), Offset(s.width * .8, s.height * .8), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A sign with its slash when it is a prohibition.
class SignIcon extends StatelessWidget {
  final RoadSign sign;
  final double size;
  const SignIcon({super.key, required this.sign, this.size = 96});

  @override
  Widget build(BuildContext context) => Stack(children: [
        RoadSignView(sign: sign, size: size),
        if (sign.shape == SignShape.prohibitSlash) SlashOverlay(size: size),
      ]);
}

const roadSigns = <RoadSign>[
  // Warning
  RoadSign('bend_right', SignGroup.warning, SignShape.triangle, Bi('Kona kali kulia', 'Sharp bend to the right'),
      Bi('Punguza mwendo; barabara inapinda kulia mbele.', 'Slow down; the road bends to the right ahead.'),
      icon: Icons.turn_right),
  RoadSign('crossroads', SignGroup.warning, SignShape.triangle, Bi('Njia panda', 'Crossroads'),
      Bi('Makutano ya barabara mbele; kuwa tayari kutoa nafasi.', 'Junction ahead; be ready to give way.'),
      icon: Icons.add),
  RoadSign('pedestrians', SignGroup.warning, SignShape.triangle, Bi('Kivuko cha watembea kwa miguu', 'Pedestrian crossing ahead'),
      Bi('Punguza mwendo na uwe tayari kusimama kwa watembea kwa miguu.', 'Slow down and be ready to stop for pedestrians.'),
      icon: Icons.directions_walk),
  RoadSign('children', SignGroup.warning, SignShape.triangle, Bi('Watoto / shule', 'Children / school'),
      Bi('Eneo la shule; watoto wanaweza kuvuka ghafla.', 'School area; children may cross suddenly.'),
      icon: Icons.escalator_warning),
  RoadSign('slippery', SignGroup.warning, SignShape.triangle, Bi('Barabara telezi', 'Slippery road'),
      Bi('Barabara inaweza kuteleza, hasa ikiwa na mvua. Epuka breki za ghafla.', 'The road may be slippery, especially when wet. Avoid sudden braking.'),
      icon: Icons.water_drop),
  RoadSign('roadworks', SignGroup.warning, SignShape.triangle, Bi('Matengenezo ya barabara', 'Road works'),
      Bi('Wafanyakazi na mashine barabarani mbele; punguza mwendo.', 'Workers and machines on the road ahead; slow down.'),
      icon: Icons.construction),
  RoadSign('animals', SignGroup.warning, SignShape.triangle, Bi('Wanyama barabarani', 'Animals on the road'),
      Bi('Mifugo au wanyama pori wanaweza kuvuka.', 'Livestock or wild animals may cross.'),
      icon: Icons.pets),
  RoadSign('signals', SignGroup.warning, SignShape.triangle, Bi('Taa za barabarani mbele', 'Traffic signals ahead'),
      Bi('Kuna taa za kuongoza magari mbele; jiandae kusimama.', 'Traffic lights ahead; be ready to stop.'),
      icon: Icons.traffic),
  RoadSign('roundabout_ahead', SignGroup.warning, SignShape.triangle, Bi('Mzunguko mbele', 'Roundabout ahead'),
      Bi('Punguza mwendo; toa nafasi kwa magari yaliyo kwenye mzunguko.', 'Slow down; give way to traffic on the roundabout.'),
      icon: Icons.roundabout_right),
  // Regulatory
  RoadSign('stop', SignGroup.regulatory, SignShape.stop, Bi('SIMAMA (STOP)', 'STOP'),
      Bi('Simama kabisa kwenye mstari, kisha endelea njia ikiwa wazi.', 'Stop completely at the line, then go when the way is clear.'),
      text: 'STOP'),
  RoadSign('give_way', SignGroup.regulatory, SignShape.giveWay, Bi('Toa njia (GIVE WAY)', 'Give way'),
      Bi('Toa nafasi kwa magari kwenye barabara kuu; simama ikibidi.', 'Give way to traffic on the main road; stop if needed.')),
  RoadSign('no_entry', SignGroup.regulatory, SignShape.noEntry, Bi('Hakuna kuingia', 'No entry'),
      Bi('Magari hayaruhusiwi kuingia upande huu.', 'Vehicles may not enter from this side.')),
  RoadSign('speed_50', SignGroup.regulatory, SignShape.speed, Bi('Kikomo cha mwendo 50', 'Speed limit 50'),
      Bi('Usizidi kilomita 50 kwa saa.', 'Do not exceed 50 km/h.'),
      text: '50'),
  RoadSign('no_overtaking', SignGroup.regulatory, SignShape.prohibitSlash, Bi('Hakuna kupita magari', 'No overtaking'),
      Bi('Usipite gari lingine katika eneo hili.', 'Do not overtake another vehicle here.'),
      icon: Icons.directions_car),
  RoadSign('no_u_turn', SignGroup.regulatory, SignShape.prohibitSlash, Bi('Hakuna kugeuza (U-turn)', 'No U-turn'),
      Bi('Hairuhusiwi kugeuza gari kurudi ulikotoka.', 'You may not turn round to go back.'),
      icon: Icons.u_turn_left),
  RoadSign('no_parking', SignGroup.regulatory, SignShape.prohibitSlash, Bi('Hakuna maegesho', 'No parking'),
      Bi('Usiegeshe gari hapa.', 'Do not park here.'),
      text: 'P'),
  RoadSign('no_left_turn', SignGroup.regulatory, SignShape.prohibitSlash, Bi('Hakuna kugeuka kushoto', 'No left turn'),
      Bi('Hairuhusiwi kugeuka kushoto.', 'Turning left is not allowed.'),
      icon: Icons.turn_left),
  RoadSign('keep_left', SignGroup.regulatory, SignShape.mandatory, Bi('Kaa kushoto', 'Keep left'),
      Bi('Pita upande wa kushoto wa kizuizi au kisiwa.', 'Pass on the left of the obstruction or island.'),
      icon: Icons.south_west),
  RoadSign('mandatory_roundabout', SignGroup.regulatory, SignShape.mandatory, Bi('Mzunguko', 'Roundabout'),
      Bi('Fuata mwelekeo wa mzunguko.', 'Follow the direction of the roundabout.'),
      icon: Icons.roundabout_left),
  // Information
  RoadSign('hospital', SignGroup.information, SignShape.info, Bi('Hospitali', 'Hospital'),
      Bi('Hospitali iko karibu; epuka kelele.', 'Hospital nearby; avoid noise.'),
      icon: Icons.local_hospital),
  RoadSign('parking', SignGroup.information, SignShape.info, Bi('Maegesho', 'Parking'),
      Bi('Eneo la kuegesha magari.', 'Parking area.'),
      text: 'P'),
  RoadSign('fuel', SignGroup.information, SignShape.info, Bi('Kituo cha mafuta', 'Filling station'),
      Bi('Kituo cha mafuta kiko mbele.', 'Filling station ahead.'),
      icon: Icons.local_gas_station),
  RoadSign('crossing_info', SignGroup.information, SignShape.info, Bi('Kivuko cha watembea kwa miguu', 'Pedestrian crossing'),
      Bi('Hapa ni kivuko; watembea kwa miguu wana haki ya njia.', 'This is a crossing; pedestrians have right of way.'),
      icon: Icons.directions_walk),
];
