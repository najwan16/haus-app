import 'package:flutter_test/flutter_test.dart';
import 'package:haus/models/haus_models.dart';

void main() {
  test('volume dan progres dihitung dari jadwal completed saja', () {
    const events = [
      WaterEvent(id:'1',scheduleId:'a',time:'08:00',ml:250,status:'completed'),
      WaterEvent(id:'2',scheduleId:'b',time:'10:00',ml:250,status:'pending'),
    ];
    final summary=DaySummary(events);
    expect(summary.targetMl,500);
    expect(summary.consumedMl,250);
    expect(summary.percent,0.5);
    expect(summary.completeCount,1);
  });
  test('jadwal kosong aman', () {
    expect(const DaySummary([]).percent,0);
  });
}
