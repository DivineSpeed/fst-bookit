import '../models/paginated_response.dart';
import '../models/student/student_model.dart';
import '../services/student_service.dart';

/// Repository for student operations.
class StudentRepository {
  /// Backing API service for remote student operations.
  final StudentService _service;

  /// Creates a repository with a required [StudentService].
  StudentRepository({required StudentService service}) : _service = service;

  /// Uploads students from CSV using multipart/form-data.
  Future<StudentUploadResult> uploadStudentsCsv({
    required String filePath,
  }) async {
    return await _service.uploadStudentsCsv(filePath: filePath);
  }

  /// Fetches a paginated list of students.
  Future<PaginatedResponse<Student>> getStudents({
    int page = 1,
    int limit = 20,
    String? section,
    String? club,
    String? search,
    String? sort,
  }) async {
    return await _service.getStudents(
      page: page,
      limit: limit,
      section: section,
      club: club,
      search: search,
      sort: sort,
    );
  }

  /// Fetches one student by id.
  Future<Student> getStudentById(String studentId) async {
    return await _service.getStudentById(studentId);
  }

  /// Deletes one student by id.
  Future<bool> deleteStudent(String studentId) async {
    return await _service.deleteStudent(studentId);
  }

  /// Deletes students by section.
  Future<bool> deleteStudentsBySection(String section) async {
    return await _service.deleteStudentsBySection(section);
  }

  /// Deletes all students when [confirm] is true.
  Future<bool> deleteAllStudents({required bool confirm}) async {
    return await _service.deleteAllStudents(confirm: confirm);
  }

  /// Fetches distinct student sections.
  Future<List<String>> getSections() async {
    return await _service.getSections();
  }

  /// Fetches distinct student clubs.
  Future<List<String>> getClubs() async {
    return await _service.getClubs();
  }
}
