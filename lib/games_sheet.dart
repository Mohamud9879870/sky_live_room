import 'dart:math';
import 'package:flutter/material.dart';

class RoomGamesSheet extends StatefulWidget {
  final int currentCoins;
  final void Function(int newCoins, String logMessage) onGameFinished;

  const RoomGamesSheet({
    super.key,
    required this.currentCoins,
    required this.onGameFinished,
  });

  @override
  State<RoomGamesSheet> createState() => _RoomGamesSheetState();
}

class _RoomGamesSheetState extends State<RoomGamesSheet> {
  final Random _random = Random();
  late int _coins;
  String _statusText = 'اختر لعبة وابدأ التحدي (تكلفة اللعب 50 عملة)';

  @override
  void initState() {
    super.initState();
    _coins = widget.currentCoins;
  }

  void _playDice() {
    const entryCost = 50;
    if (_coins < entryCost) {
      setState(() => _statusText = 'رصيدك لا يكفي! اشحن عملات أولاً.');
      return;
    }

    final myRoll = _random.nextInt(6) + 1;
    final rivalRoll = _random.nextInt(6) + 1;
    int delta = -entryCost;
    String msg;

    if (myRoll > rivalRoll) {
      delta = 100;
      msg = '🎲 فزت في النرد ($myRoll مقابل $rivalRoll) وربحت +100 عملة!';
    } else if (myRoll == rivalRoll) {
      delta = 0;
      msg = '🎲 تعادل في النرد ($myRoll مقابل $rivalRoll) واستعدت عملاتك.';
    } else {
      msg = '🎲 خسرت في النرد ($myRoll مقابل $rivalRoll) (-50 عملة).';
    }

    setState(() {
      _coins += delta;
      _statusText = msg;
    });
    widget.onGameFinished(_coins, msg);
  }

  void _playLuckyWheel() {
    const entryCost = 50;
    if (_coins < entryCost) {
      setState(() => _statusText = 'رصيدك لا يكفي! اشحن عملات أولاً.');
      return;
    }

    final prizes = [-50, 0, 50, 150, 300];
    final prize = prizes[_random.nextInt(prizes.length)];
    final delta = prize - entryCost;
    final msg = prize > 0
        ? '🎡 عجلة الحظ منحتك جائزة $prize عملة (صافي ${delta >= 0 ? '+$delta' : '$delta'})!'
        : '🎡 عجلة الحظ لم تحالفك هذه المرة (-50 عملة).';

    setState(() {
      _coins += delta;
      _statusText = msg;
    });
    widget.onGameFinished(_coins, msg);
  }

  void _playRps(String userChoice) {
    const entryCost = 50;
    if (_coins < entryCost) {
      setState(() => _statusText = 'رصيدك لا يكفي! اشحن عملات أولاً.');
      return;
    }

    const choices = ['حجر', 'ورقة', 'مقص'];
    final botChoice = choices[_random.nextInt(choices.length)];

    final wins =
        (userChoice == 'حجر' && botChoice == 'مقص') ||
        (userChoice == 'ورقة' && botChoice == 'حجر') ||
        (userChoice == 'مقص' && botChoice == 'ورقة');

    int delta = -entryCost;
    String msg;

    if (userChoice == botChoice) {
      delta = 0;
      msg = '✊ تعادل ($userChoice ضد $botChoice) — لم تُخصم عملات.';
    } else if (wins) {
      delta = 100;
      msg = '🏆 فزت ($userChoice تغلب $botChoice) وربحت +100 عملة!';
    } else {
      msg = '😅 خسرت ($userChoice أمام $botChoice) (-50 عملة).';
    }

    setState(() {
      _coins += delta;
      _statusText = msg;
    });
    widget.onGameFinished(_coins, msg);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ألعاب الغرفة التفاعلية',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text('رصيدك: $_coins 🪙'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _statusText,
              style: const TextStyle(color: Colors.amber),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _playDice,
                    icon: const Icon(Icons.casino),
                    label: const Text('لعبة النرد'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _playLuckyWheel,
                    icon: const Icon(Icons.track_changes),
                    label: const Text('عجلة الحظ'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text('حجر - ورقة - مقص:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _playRps('حجر'),
                    child: const Text('🪨 حجر'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _playRps('ورقة'),
                    child: const Text('📄 ورقة'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _playRps('مقص'),
                    child: const Text('✂️ مقص'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}