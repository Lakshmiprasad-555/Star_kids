import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _base = 'http://10.98.42.201:5000/api';

  // ── Token Management ──────────────────────────────────────────────────────
  static Future<String?> getToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _parse(http.Response r) async {
    try {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      if (r.statusCode == 401) {
        final p = await SharedPreferences.getInstance();
        await p.clear();
      }
      return body;
    } catch (_) {
      return {'success': false, 'message': 'Server error (${r.statusCode})'};
    }
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  AUTHENTICATION
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final r = await http.post(Uri.parse('$_base/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final r = await http.get(Uri.parse('$_base/auth/profile'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> changePassword(
      String oldPw, String newPw) async {
    final r = await http.put(Uri.parse('$_base/auth/change-password'),
        headers: await _headers(),
        body: jsonEncode({'oldPassword': oldPw, 'newPassword': newPw}));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> resetPassword(
      String userId, String newPw) async {
    final r = await http.put(Uri.parse('$_base/auth/reset-password'),
        headers: await _headers(),
        body: jsonEncode({'userId': userId, 'newPassword': newPw}));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> updateFcmToken(String token) async {
    final r = await http.put(Uri.parse('$_base/auth/fcm-token'),
        headers: await _headers(), body: jsonEncode({'fcmToken': token}));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  DASHBOARD
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getDashboard(String role) async {
    final r = await http
        .get(Uri.parse('$_base/dashboard/$role'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  STUDENTS
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getStudents({int? classNo}) async {
    final q = classNo != null ? '?class=$classNo' : '';
    final r = await http.get(Uri.parse('$_base/students$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getStudent(String id) async {
    final r = await http.get(Uri.parse('$_base/students/$id'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> addStudent(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/students'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> updateStudent(
      String id, Map<String, dynamic> data) async {
    final r = await http.put(Uri.parse('$_base/students/$id'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> removeStudent(String id) async {
    final r = await http.delete(Uri.parse('$_base/students/$id'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> promoteAll() async {
    final r = await http.put(Uri.parse('$_base/students/promote-all'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getMyChild() async {
    final r = await http.get(Uri.parse('$_base/students/my-child'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  TEACHERS
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getTeachers() async {
    final r =
        await http.get(Uri.parse('$_base/teachers'), headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> addTeacher(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/teachers'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> updateTeacher(
      String teacherId, Map<String, dynamic> data) async {
    final r = await http.put(Uri.parse('$_base/teachers/$teacherId'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> removeTeacher(String id) async {
    final r = await http.delete(Uri.parse('$_base/teachers/$id'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getMyClass() async {
    final r = await http.get(Uri.parse('$_base/teachers/my-class'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  ATTENDANCE (Students)
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> markAttendance(
      int classNo, String date, List<Map<String, dynamic>> records) async {
    final r = await http.post(Uri.parse('$_base/attendance/mark'),
        headers: await _headers(),
        body:
            jsonEncode({'classNo': classNo, 'date': date, 'records': records}));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getAttendanceByClass(
      int classNo, String date) async {
    final r = await http.get(
        Uri.parse('$_base/attendance?class=$classNo&date=$date'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getAttendanceByStudent(String studentId,
      {String? from, String? to}) async {
    String q = (from != null && to != null) ? '?from=$from&to=$to' : '';
    final r = await http.get(
        Uri.parse('$_base/attendance/student/$studentId$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getSchoolAttendanceReport(
      {String? date}) async {
    final q = date != null ? '?date=$date' : '';
    final r = await http.get(Uri.parse('$_base/attendance/report$q'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  HOMEWORK
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getHomework({int? classNo}) async {
    final q = classNo != null ? '?class=$classNo' : '';
    final r = await http.get(Uri.parse('$_base/homework$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> addHomework(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/homework'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> deleteHomework(String id) async {
    final r = await http.delete(Uri.parse('$_base/homework/$id'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  MARKS
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getMarksByStudent(
      String studentId) async {
    final r = await http.get(Uri.parse('$_base/marks/student/$studentId'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getMarksByClass(int classNo) async {
    final r = await http.get(Uri.parse('$_base/marks/class/$classNo'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> enterMarksBulk(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/marks/bulk'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  NOTICES
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getNotices({String? target}) async {
    final q = target != null ? '?target=$target' : '';
    final r = await http.get(Uri.parse('$_base/notices$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> createNotice(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/notices'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> deleteNotice(String id) async {
    final r = await http.delete(Uri.parse('$_base/notices/$id'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — FEE STRUCTURE
  // ═════════════════════════════════════════════════════════════════════════

  /// GET /api/fees/structure — all class fee structures
  static Future<Map<String, dynamic>> getFeeStructure() async {
    final r = await http.get(Uri.parse('$_base/fees/structure'),
        headers: await _headers());
    return _parse(r);
  }

  /// POST /api/fees/structure — set annual fee for a class
  static Future<Map<String, dynamic>> setFeeStructure(
      int classNo, double amount,
      {String? academicYear}) async {
    final r = await http.post(Uri.parse('$_base/fees/structure'),
        headers: await _headers(),
        body: jsonEncode({
          'classNo': classNo,
          'annualAmount': amount,
          if (academicYear != null) 'academicYear': academicYear,
        }));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — ASSIGNMENT & REPORTING
  // ═════════════════════════════════════════════════════════════════════════

  /// POST /api/fees/assign — assign fees to all active students from structure
  static Future<Map<String, dynamic>> assignFees({String? academicYear}) async {
    final r = await http.post(Uri.parse('$_base/fees/assign'),
        headers: await _headers(),
        body: jsonEncode(
            {if (academicYear != null) 'academicYear': academicYear}));
    return _parse(r);
  }

  /// GET /api/fees/summary
  static Future<Map<String, dynamic>> getFeeSummary({String? year}) async {
    final q = year != null ? '?year=$year' : '';
    final r = await http.get(Uri.parse('$_base/fees/summary$q'),
        headers: await _headers());
    return _parse(r);
  }

  /// GET /api/fees/defaulters
  static Future<Map<String, dynamic>> getFeeDefaulters({String? year}) async {
    final q = year != null ? '?year=$year' : '';
    final r = await http.get(Uri.parse('$_base/fees/defaulters$q'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — COMMUNICATION
  // ═════════════════════════════════════════════════════════════════════════

  /// POST /api/fees/send-reminders
  static Future<Map<String, dynamic>> sendFeeReminders(
      {String? academicYear}) async {
    final r = await http.post(Uri.parse('$_base/fees/send-reminders'),
        headers: await _headers(),
        body: jsonEncode(
            {if (academicYear != null) 'academicYear': academicYear}));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — CLASS-WISE & STUDENT-WISE
  // ═════════════════════════════════════════════════════════════════════════

  /// GET /api/fees/class/:classNo
  static Future<Map<String, dynamic>> getClassFees(int classNo,
      {String? year}) async {
    final q = year != null ? '?year=$year' : '';
    final r = await http.get(Uri.parse('$_base/fees/class/$classNo$q'),
        headers: await _headers());
    return _parse(r);
  }

  /// GET /api/fees/student/:studentId
  static Future<Map<String, dynamic>> getStudentFee(String studentId,
      {String? year}) async {
    final q = year != null ? '?year=$year' : '';
    final r = await http.get(Uri.parse('$_base/fees/student/$studentId$q'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — PRINCIPAL OPERATIONS (Update, Payment, Waive)
  // ═════════════════════════════════════════════════════════════════════════

  /// PUT /api/fees/student/:studentId/amount — override individual student's annual fee
  static Future<Map<String, dynamic>> updateStudentFeeAmount(
      String studentId, double amount,
      {String? note}) async {
    final r = await http.put(Uri.parse('$_base/fees/student/$studentId/amount'),
        headers: await _headers(),
        body: jsonEncode(
            {'annualAmount': amount, if (note != null) 'note': note}));
    return _parse(r);
  }

  /// POST /api/fees/student/:studentId/pay — record a payment (principal only)
  static Future<Map<String, dynamic>> recordPayment(
      String studentId, double amount,
      {String? note, String? date}) async {
    final r = await http.post(Uri.parse('$_base/fees/student/$studentId/pay'),
        headers: await _headers(),
        body: jsonEncode({
          'amount': amount,
          if (note != null) 'note': note,
          if (date != null) 'date': date,
        }));
    return _parse(r);
  }

  /// DELETE /api/fees/student/:studentId/pay/:paymentId — remove wrong entry
  static Future<Map<String, dynamic>> deletePaymentEntry(
      String studentId, String paymentId) async {
    final r = await http.delete(
        Uri.parse('$_base/fees/student/$studentId/pay/$paymentId'),
        headers: await _headers());
    return _parse(r);
  }

  /// PUT /api/fees/student/:studentId/waive
  static Future<Map<String, dynamic>> waiveStudentFee(String studentId,
      {String? note}) async {
    final r = await http.put(Uri.parse('$_base/fees/student/$studentId/waive'),
        headers: await _headers(),
        body: jsonEncode({if (note != null) 'note': note}));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  FEES — PARENT VIEW
  // ═════════════════════════════════════════════════════════════════════════

  /// GET /api/fees/my-fees — parent views own child's fee
  static Future<Map<String, dynamic>> getMyChildFees({String? year}) async {
    final q = year != null ? '?year=$year' : '';
    final r = await http.get(Uri.parse('$_base/fees/my-fees$q'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  EVENTS
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getEvents() async {
    final r =
        await http.get(Uri.parse('$_base/events'), headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> createEvent(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/events'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> deleteEvent(String id) async {
    final r = await http.delete(Uri.parse('$_base/events/$id'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  TIMETABLE
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getTimetable(
      {int? classNo, int? month, int? year}) async {
    final params = <String, String>{};
    if (classNo != null) params['class'] = classNo.toString();
    if (month != null) params['month'] = month.toString();
    if (year != null) params['year'] = year.toString();
    final uri = Uri.parse('$_base/timetable').replace(queryParameters: params);
    final r = await http.get(uri, headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> addTimetablePeriod(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/timetable'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> updateTimetablePeriod(
      String id, Map<String, dynamic> body) async {
    final r = await http.put(Uri.parse('$_base/timetable/$id'),
        headers: await _headers(), body: jsonEncode(body));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> deleteTimetablePeriod(String id) async {
    final r = await http.delete(Uri.parse('$_base/timetable/$id'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> copyTimetable({
    int? classNo,
    required int fromMonth,
    required int fromYear,
    required int toMonth,
    required int toYear,
  }) async {
    final r = await http.post(Uri.parse('$_base/timetable/copy'),
        headers: await _headers(),
        body: jsonEncode({
          if (classNo != null) 'classNo': classNo,
          'fromMonth': fromMonth,
          'fromYear': fromYear,
          'toMonth': toMonth,
          'toYear': toYear,
        }));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  MESSAGES
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getContacts() async {
    final r = await http.get(Uri.parse('$_base/messages/contacts'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getThread(String uid) async {
    final r = await http.get(Uri.parse('$_base/messages/$uid'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> sendMessage(
      String receiverId, String message) async {
    final r = await http.post(Uri.parse('$_base/messages'),
        headers: await _headers(),
        body: jsonEncode({'receiverId': receiverId, 'message': message}));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  LEAVE
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> applyLeave(
      Map<String, dynamic> data) async {
    final r = await http.post(Uri.parse('$_base/leave'),
        headers: await _headers(), body: jsonEncode(data));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getMyLeaves() async {
    final r = await http.get(Uri.parse('$_base/leave/my-leaves'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getAllLeaves({String? status}) async {
    final q = status != null ? '?status=$status' : '';
    final r =
        await http.get(Uri.parse('$_base/leave$q'), headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> updateLeave(
      String id, String status) async {
    final r = await http.put(Uri.parse('$_base/leave/$id'),
        headers: await _headers(), body: jsonEncode({'status': status}));
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  GALLERY
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getGallery({int? classNo}) async {
    final q = classNo != null ? '?class=$classNo' : '';
    final r = await http.get(Uri.parse('$_base/gallery$q'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  TRANSPORT
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getTransport() async {
    final r = await http.get(Uri.parse('$_base/transport'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  TEACHER ATTENDANCE
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> markTeacherAttendance(
      String date, List<Map<String, dynamic>> records) async {
    final r = await http.post(Uri.parse('$_base/teacher-attendance/mark'),
        headers: await _headers(),
        body: jsonEncode({'date': date, 'records': records}));
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getTeacherAttendanceByDate(
      {String? date}) async {
    final q = date != null ? '?date=$date' : '';
    final r = await http.get(Uri.parse('$_base/teacher-attendance$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getTeacherAttendanceByTeacher(
      String teacherId,
      {String? from,
      String? to}) async {
    String q = (from != null && to != null) ? '?from=$from&to=$to' : '';
    final r = await http.get(
        Uri.parse('$_base/teacher-attendance/teacher/$teacherId$q'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> getAllTeachersForAttendance() async {
    final r = await http.get(Uri.parse('$_base/teacher-attendance/teachers'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> toggleTeacherAttendancePermission(
      String teacherId) async {
    final r = await http.put(
        Uri.parse('$_base/teacher-attendance/permission/$teacherId'),
        headers: await _headers());
    return _parse(r);
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  STUDENT CREDENTIALS
  // ═════════════════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getStudentCredentials(
      String studentId) async {
    final r = await http.get(
        Uri.parse('$_base/students/$studentId/credentials'),
        headers: await _headers());
    return _parse(r);
  }

  static Future<Map<String, dynamic>> resetStudentParentPassword(
      String studentId) async {
    final r = await http.post(
        Uri.parse('$_base/students/$studentId/reset-password'),
        headers: await _headers());
    return _parse(r);
  }
}
