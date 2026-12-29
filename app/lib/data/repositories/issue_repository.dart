import '../models/issue/issue_model.dart';
import '../services/issue_service.dart';

/// Repository for issue report operations.
///
/// Provides an abstraction layer between the service and view models,
/// consistent with the pattern used throughout the application.
class IssueRepository {
  final IssueService _issueService;

  IssueRepository({required IssueService issueService})
      : _issueService = issueService;

  Future<IssueModel> createIssue({
    required String token,
    required String resourceId,
    required IssueType type,
    required String description,
    List<String> imagePaths = const [],
  }) =>
      _issueService.createIssue(
        token: token,
        resourceId: resourceId,
        type: type,
        description: description,
        imagePaths: imagePaths,
      );

  Future<IssuesPage> getMyIssues({
    required String token,
    IssueStatus? status,
    IssueType? type,
    String? search,
    int page = 1,
    int limit = 20,
  }) =>
      _issueService.getMyIssues(
        token: token,
        status: status,
        type: type,
        search: search,
        page: page,
        limit: limit,
      );

  Future<IssuesPage> getAllIssues({
    required String token,
    IssueStatus? status,
    IssueType? type,
    String? resourceId,
    String? search,
    int page = 1,
    int limit = 20,
  }) =>
      _issueService.getAllIssues(
        token: token,
        status: status,
        type: type,
        resourceId: resourceId,
        search: search,
        page: page,
        limit: limit,
      );

  Future<IssueModel> getIssueById({
    required String token,
    required String id,
  }) =>
      _issueService.getIssueById(token: token, id: id);

  Future<IssueModel> updateIssueStatus({
    required String token,
    required String id,
    required IssueStatus status,
  }) =>
      _issueService.updateIssueStatus(token: token, id: id, status: status);

  Future<void> deleteIssue({
    required String token,
    required String id,
  }) =>
      _issueService.deleteIssue(token: token, id: id);
}