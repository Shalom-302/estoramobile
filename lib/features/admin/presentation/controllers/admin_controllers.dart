import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';
import '../../../properties/presentation/controllers/property_list_controller.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../providers/admin_providers.dart';

/// Déballe un `Either` : lance le [Failure] (capté par `AsyncValue`) ou
/// renvoie la valeur.
T _unwrap<T>(Either<Failure, T> result) => result.match((f) => throw f, (v) => v);

// ---------------------------------------------------------------------------
// Annonces à vérifier
// ---------------------------------------------------------------------------

/// File des annonces en attente de vérification, les plus anciennes d'abord.
class PendingPropertiesController
    extends AutoDisposeAsyncNotifier<List<Property>> {
  @override
  Future<List<Property>> build() => _fetch();

  Future<List<Property>> _fetch() async {
    final result =
        await ref.read(getPendingPropertiesUseCaseProvider).call(const NoParams());
    return [..._unwrap(result)]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  /// Publie ou rejette une annonce, puis recharge la file. Le catalogue
  /// public est rechargé lui aussi : une annonce publiée doit y apparaître.
  Future<Either<Failure, Property>> decide(VerificationDecision decision) async {
    final result = await ref.read(decidePropertyUseCaseProvider).call(decision);
    if (result.isRight()) {
      ref.invalidate(propertyListControllerProvider);
      await refresh();
    }
    return result;
  }
}

final pendingPropertiesControllerProvider = AsyncNotifierProvider.autoDispose<
    PendingPropertiesController, List<Property>>(
  PendingPropertiesController.new,
);

/// Justificatifs d'une annonce (clé : identifiant du bien).
final propertyDocumentsProvider = FutureProvider.autoDispose
    .family<List<PropertyDocumentInfo>, int>((ref, propertyId) async {
  final result =
      await ref.read(getPropertyDocumentsUseCaseProvider).call(propertyId);
  return _unwrap(result);
});

// ---------------------------------------------------------------------------
// Abonnements
// ---------------------------------------------------------------------------

/// État affiché dans l'onglet « Abonnements » (en attente par défaut).
final adminSubscriptionFilterProvider =
    StateProvider.autoDispose<SubscriptionStatus>(
  (ref) => SubscriptionStatus.enAttente,
);

class AdminSubscriptionsController
    extends AutoDisposeAsyncNotifier<List<AdminSubscription>> {
  @override
  Future<List<AdminSubscription>> build() {
    // Changer de filtre recharge la liste.
    final status = ref.watch(adminSubscriptionFilterProvider);
    return _fetch(status);
  }

  Future<List<AdminSubscription>> _fetch(SubscriptionStatus status) async {
    final result =
        await ref.read(getAdminSubscriptionsUseCaseProvider).call(status);
    return _unwrap(result);
  }

  Future<void> refresh() async {
    final status = ref.read(adminSubscriptionFilterProvider);
    state = await AsyncValue.guard(() => _fetch(status));
  }

  Future<Either<Failure, AdminSubscription>> activate({
    required int id,
    required int months,
    String? adminNote,
  }) async {
    final result = await ref.read(activateSubscriptionUseCaseProvider).call(
          SubscriptionDecisionParams(id: id, months: months, adminNote: adminNote),
        );
    if (result.isRight()) await refresh();
    return result;
  }

  Future<Either<Failure, AdminSubscription>> cancel({
    required int id,
    String? adminNote,
  }) async {
    final result = await ref.read(cancelSubscriptionUseCaseProvider).call(
          SubscriptionDecisionParams(id: id, adminNote: adminNote),
        );
    if (result.isRight()) await refresh();
    return result;
  }
}

final adminSubscriptionsControllerProvider = AsyncNotifierProvider.autoDispose<
    AdminSubscriptionsController, List<AdminSubscription>>(
  AdminSubscriptionsController.new,
);

// ---------------------------------------------------------------------------
// Signalements
// ---------------------------------------------------------------------------

/// État affiché dans l'onglet « Signalements » (ouverts par défaut).
final adminReportFilterProvider = StateProvider.autoDispose<ReportStatus>(
  (ref) => ReportStatus.ouvert,
);

class AdminReportsController
    extends AutoDisposeAsyncNotifier<List<PropertyReport>> {
  @override
  Future<List<PropertyReport>> build() {
    final status = ref.watch(adminReportFilterProvider);
    return _fetch(status);
  }

  Future<List<PropertyReport>> _fetch(ReportStatus status) async {
    final result = await ref.read(getReportsUseCaseProvider).call(status);
    return _unwrap(result);
  }

  Future<void> refresh() async {
    final status = ref.read(adminReportFilterProvider);
    state = await AsyncValue.guard(() => _fetch(status));
  }

  Future<Either<Failure, PropertyReport>> resolve(
    ResolveReportParams params,
  ) async {
    final result = await ref.read(resolveReportUseCaseProvider).call(params);
    if (result.isRight()) {
      // Une annonce retirée doit disparaître du catalogue.
      if (params.unpublish) ref.invalidate(propertyListControllerProvider);
      await refresh();
    }
    return result;
  }
}

final adminReportsControllerProvider = AsyncNotifierProvider.autoDispose<
    AdminReportsController, List<PropertyReport>>(
  AdminReportsController.new,
);

// ---------------------------------------------------------------------------
// Membres
// ---------------------------------------------------------------------------

/// Texte recherché dans l'onglet « Membres » (nom ou numéro).
final adminMemberQueryProvider = StateProvider.autoDispose<String>((ref) => '');

class AdminMembersController extends AutoDisposeAsyncNotifier<List<Member>> {
  @override
  Future<List<Member>> build() {
    final query = ref.watch(adminMemberQueryProvider);
    return _fetch(query);
  }

  Future<List<Member>> _fetch(String query) async {
    final result = await ref.read(getMembersUseCaseProvider).call(query);
    return _unwrap(result);
  }

  Future<void> refresh() async {
    final query = ref.read(adminMemberQueryProvider);
    state = await AsyncValue.guard(() => _fetch(query));
  }

  /// Remplace le membre modifié dans la liste affichée, sans tout recharger.
  void _replace(Member updated) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final m in current) m.id == updated.id ? updated : m,
    ]);
  }

  Future<Either<Failure, Member>> setRole({
    required int id,
    required MemberRole role,
  }) async {
    final result = await ref
        .read(setMemberRoleUseCaseProvider)
        .call(SetMemberRoleParams(id: id, role: role));
    result.match((_) {}, _replace);
    return result;
  }

  Future<Either<Failure, Member>> setCertification({
    required int id,
    required bool isCertified,
  }) async {
    final result = await ref
        .read(setMemberCertificationUseCaseProvider)
        .call(SetCertificationParams(id: id, isCertified: isCertified));
    result.match((_) {}, _replace);
    return result;
  }
}

final adminMembersControllerProvider =
    AsyncNotifierProvider.autoDispose<AdminMembersController, List<Member>>(
  AdminMembersController.new,
);
