import 'package:fst_book_it/ui/issues/view/issue_view.dart';
import 'package:go_router/go_router.dart';

import '../data/models/resource/resource_model.dart';
import '../data/models/type/resource_type_model.dart';
import '../ui/email_verif/view/email_verif_view.dart';
import '../ui/history/view/history_view.dart';
import '../ui/home/view/home_view.dart';
import '../ui/login/view/login_view.dart';
import '../ui/navbar/view/narbar_view.dart';
import '../ui/onboarding/view/onboarding_view.dart';
import '../ui/profile/view/profile_view.dart';
import '../ui/reservations/view/reservation_view.dart';
import '../ui/resources/view/add_resource_view.dart';
import '../ui/resources/view/edit_resource_view.dart';
import '../ui/resources/view/resource_detail_view.dart';
import '../ui/resources/view/resources_view.dart';
import '../ui/signup/view/sign_up_view.dart';
import '../ui/students/view/students_view.dart';
import '../ui/types/view/add_type_view.dart';
import '../ui/types/view/edit_type_view.dart';
import '../ui/types/view/type_detail_view.dart';
import '../ui/types/view/types_view.dart';

/// GoRouter configuration for the FST BookIT application.
///
/// This router manages all navigation routes in the application using the `go_router` package.
final router = GoRouter(
  initialLocation: OnboardingView.routeName,
  routes: [
    /// Route for the onboarding screen.
    GoRoute(
      path: OnboardingView.routeName,
      builder: (context, state) => OnboardingView(),
    ),

    /// Route for the sign-up screen.
    GoRoute(
      path: SignUpView.routeName,
      builder: (context, state) => SignUpView(),
    ),

    /// Route for the login screen.
    GoRoute(
      path: LoginView.routeName,
      builder: (context, state) => LoginView(),
    ),

    /// Route for the profile screen.
    GoRoute(
      path: ProfileView.routeName,
      builder: (context, state) => const ProfileView(),
    ),

    /// Route for the email verification screen.
    GoRoute(
      path: EmailVerifView.routeName,
      builder: (context, state) => const EmailVerifView(),
    ),

    /// Route for the navbar screen.
    GoRoute(
      path: NavBarView.routeName,
      builder: (context, state) => const NavBarView(),
    ),

    /// Route to Home screen (admin/teacher/club navbar first screen).
    GoRoute(
      path: HomeView.routeName,
      builder: (context, state) => const HomeView(),
    ),

    /// Route for the resources types screen (admin navbar second screen).
    GoRoute(
      path: TypesView.routeName,
      builder: (context, state) => const TypesView(),
    ),

    /// Route for the add resource type screen (admin navbar second screen -> add type).
    GoRoute(
      path: AddTypeView.routeName,
      builder: (context, state) => const AddTypeView(),
    ),

    /// Route for editing an existing resource type.
    GoRoute(
      path: EditTypeView.routeName,
      builder: (context, state) {
        final type = state.extra! as ResourceTypeModel;
        return EditTypeView(resourceType: type);
      },
    ),

    /// Route for the resource type detail screen.
    GoRoute(
      path: TypeDetailView.routeName,
      builder: (context, state) {
        final type = state.extra! as ResourceTypeModel;
        return TypeDetailView(resourceType: type);
      },
    ),

    /// Route for the resources screen (admin navbar third screen | teacher/club second screen).
    GoRoute(
      path: ResourcesView.routeName,
      builder: (context, state) => const ResourcesView(),
    ),

    /// Route for resource details.
    GoRoute(
      path: ResourceDetailView.routeName,
      builder: (context, state) {
        final resource = state.extra! as ResourceModel;
        return ResourceDetailView(resource: resource);
      },
    ),

    /// Route for adding a new resource (admin navbar third screen -> add resource).
    GoRoute(
      path: AddResourceView.routeName,
      builder: (context, state) => const AddResourceView(),
    ),

    /// Route for editing an existing resource.
    GoRoute(
      path: EditResourceView.routeName,
      builder: (context, state) {
        final resource = state.extra! as ResourceModel;
        return EditResourceView(resource: resource);
      },
    ),

    /// Route for the reservations screen (admin navbar fourth screen | teacher/club third screen).
    GoRoute(
      path: ReservationView.routeName,
      builder: (context, state) => const ReservationView(),
    ),

    /// Route for the history screen (teacher/club navbar fourth screen).
    GoRoute(
      path: HistoryView.routeName,
      builder: (context, state) => const HistoryView(),
    ),

    /// Route for the students screen.
    GoRoute(
      path: StudentsView.routeName,
      builder: (context, state) => const StudentsView(),
    ),

    ///
    GoRoute(
      path: IssueView.routeName,
      builder: (context, state) => const IssueView(),
    ),
  ],
);
