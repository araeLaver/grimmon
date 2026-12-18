class AttendanceReward {
  final int day;
  final int tickets;
  final int schoolPoints;
  final String label;

  const AttendanceReward({
    required this.day,
    required this.tickets,
    required this.schoolPoints,
    required this.label,
  });

  static const List<AttendanceReward> sevenDayTable = [
    AttendanceReward(day: 1, tickets: 2, schoolPoints: 20, label: '1일차'),
    AttendanceReward(day: 2, tickets: 2, schoolPoints: 25, label: '2일차'),
    AttendanceReward(day: 3, tickets: 3, schoolPoints: 35, label: '3일차'),
    AttendanceReward(day: 4, tickets: 2, schoolPoints: 30, label: '4일차'),
    AttendanceReward(day: 5, tickets: 3, schoolPoints: 45, label: '5일차'),
    AttendanceReward(day: 6, tickets: 4, schoolPoints: 60, label: '6일차'),
    AttendanceReward(day: 7, tickets: 10, schoolPoints: 150, label: '7일 대박!'),
  ];
}
