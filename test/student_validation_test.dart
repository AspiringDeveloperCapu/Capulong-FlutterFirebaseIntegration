import 'package:firebase_student_records/student_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Baseline validation (required fields)', () {
    test('accepts a complete, valid record', () {
      expect(
        validateStudentDetails(
          studentId: '2026-001',
          name: 'Ana Reyes',
          course: 'BSCS',
        ),
        isNull,
      );
    });

    test('rejects a blank Student ID', () {
      expect(
        validateStudentDetails(
          studentId: '',
          name: 'Ana Reyes',
          course: 'BSCS',
        ),
        'Student ID is required.',
      );
    });

    test('rejects a blank Student Name', () {
      expect(
        validateStudentDetails(
          studentId: '2026-001',
          name: '   ',
          course: 'BSCS',
        ),
        'Student Name is required.',
      );
    });

    test('rejects a blank Course', () {
      expect(
        validateStudentDetails(
          studentId: '2026-001',
          name: 'Ana Reyes',
          course: '',
        ),
        'Course is required.',
      );
    });

    test('rejects a malformed Student ID', () {
      expect(
        validateStudentDetails(
          studentId: '2026',
          name: 'Ana Reyes',
          course: 'BSCS',
        ),
        'Student ID must look like 2026-001 (YYYY-NNN).',
      );
    });

    test('reports the first failing field', () {
      expect(
        validateStudentDetails(
          studentId: '',
          name: '',
          course: '',
        ),
        'Student ID is required.',
      );
    });
  });

  group('Course restriction (student modification)', () {
    test('accepts BSIT', () {
      expect(
        validateStudentDetails(
          studentId: '2026-002',
          name: 'Luis Santos',
          course: 'BSIT',
        ),
        isNull,
      );
    });

    test('accepts bscs and stores it as BSCS', () {
      expect(
        validateStudentDetails(
          studentId: '2026-003',
          name: 'Mia Cruz',
          course: 'bscs',
        ),
        isNull,
      );
      expect(normalizeCourse('bscs'), 'BSCS');
    });

    test('accepts BsIt regardless of letter case', () {
      expect(
        validateStudentDetails(
          studentId: '2026-004',
          name: 'Juan Dela Cruz',
          course: 'BsIt',
        ),
        isNull,
      );
      expect(normalizeCourse('BsIt'), 'BSIT');
    });

    test('stores BSCS and BSIT in uppercase', () {
      expect(normalizeCourse('BSCS'), 'BSCS');
      expect(normalizeCourse('BSIT'), 'BSIT');
      expect(normalizeCourse('  bsit  '), 'BSIT');
    });

    test('rejects BSCSS with a clear validation message', () {
      final String? error = validateStudentDetails(
        studentId: '2026-005',
        name: 'Sample Name',
        course: 'BSCSS',
      );
      expect(error, isNotNull);
      expect(error, contains('BSCS'));
      expect(error, contains('BSIT'));
      expect(error, contains('BSCSS'));
    });

    test('rejects other courses such as BSED and BEED', () {
      expect(
        validateCourse('BSED'),
        'Course must be BSCS or BSIT only (received: BSED).',
      );
      expect(validateCourse('beed'), isNotNull);
    });
  });
}
