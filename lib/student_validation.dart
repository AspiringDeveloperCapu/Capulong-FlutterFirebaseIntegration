/// Input validation for the Student Records app.
///
/// Both the Save and the Edit actions call [validateStudentDetails], so the
/// two operations always enforce exactly the same rules.
library;

/// Courses the app accepts. Stored values are always uppercase.
const List<String> allowedCourses = <String>['BSCS', 'BSIT'];

/// Validates the Student ID field.
///
/// Expected format: `YYYY-NNN`, for example `2026-001`.
String? validateStudentId(String value) {
  final String studentId = value.trim();
  if (studentId.isEmpty) {
    return 'Student ID is required.';
  }
  if (!RegExp(r'^\d{4}-\d{3}$').hasMatch(studentId)) {
    return 'Student ID must look like 2026-001 (YYYY-NNN).';
  }
  return null;
}

/// Validates the Student Name field.
String? validateStudentName(String value) {
  final String name = value.trim();
  if (name.isEmpty) {
    return 'Student Name is required.';
  }
  if (name.length < 2) {
    return 'Student Name is too short.';
  }
  return null;
}

/// Validates the Course field.
///
/// Student modification: only `BSCS` and `BSIT` are accepted, regardless of
/// letter case. Anything else (for example `BSCSS`) is rejected with a clear
/// message.
String? validateCourse(String value) {
  final String course = value.trim().toUpperCase();
  if (course.isEmpty) {
    return 'Course is required.';
  }
  if (!allowedCourses.contains(course)) {
    return 'Course must be BSCS or BSIT only (received: ${value.trim()}).';
  }
  return null;
}

/// Returns the first validation error for the three fields, or `null` when the
/// whole record is valid.
String? validateStudentDetails({
  required String studentId,
  required String name,
  required String course,
}) {
  return validateStudentId(studentId) ??
      validateStudentName(name) ??
      validateCourse(course);
}

/// Normalizes a course value for storage: trimmed and uppercased, so `bscs`
/// is stored as `BSCS`.
String normalizeCourse(String value) => value.trim().toUpperCase();
