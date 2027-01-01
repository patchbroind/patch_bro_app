import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/features/employer/jobs/data/models/employer_job_model.dart';
import 'package:patch_bro/features/employer/jobs/presentation/widgets/job_detail_schedule_card.dart';

void main() {
  test('parses scheduled slots from API arrays and encoded JSON strings', () {
    final fromList = EmployerJobModel.fromJson(_jobJson(['morning_1', 'afternoon_2']));
    final fromJsonString = EmployerJobModel.fromJson(_jobJson('["morning_1","afternoon_2"]'));

    expect(fromList.scheduledSlotIds, ['morning_1', 'afternoon_2']);
    expect(fromJsonString.scheduledSlotIds, ['morning_1', 'afternoon_2']);
  });

  testWidgets('job schedule card displays every selected slot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final job = EmployerJobModel.fromJson(_jobJson(['morning_1', 'afternoon_2'])).toEntity();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: JobDetailScheduleCard(job: job)),
      ),
    );

    // Both selected time slots must be displayed.
    expect(find.text('8–10 AM'), findsOneWidget);
    expect(find.text('3–5 PM'), findsOneWidget);
    expect(find.text('8:00 AM – 10:00 AM'), findsOneWidget);
    expect(find.text('3:00 PM – 5:00 PM'), findsOneWidget);

    // Unselected slots are also displayed in the read-only grid.
    expect(find.text('10 AM–12 PM'), findsOneWidget);
    expect(find.text('1–3 PM'), findsOneWidget);

    // Legacy single-time label should not appear.
    expect(find.text('Time'), findsNothing);

    // Read-only schedule must not expose interactive slot controls.
    expect(find.byType(InkWell), findsNothing);
  });
}

Map<String, dynamic> _jobJson(dynamic slots) => {
  'id': 'job-1',
  'category': 'Plumbing',
  'skill': 'Pipe repair',
  'scheduled_date': '2030-01-02',
  'scheduled_time': '08:00:00',
  'scheduled_slots': slots,
  'location_address': 'Saved address',
  'description': 'Repair a leaking pipe.',
  'status': 'open',
  'created_at': '2029-12-01T00:00:00Z',
  'updated_at': '2029-12-01T00:00:00Z',
};
