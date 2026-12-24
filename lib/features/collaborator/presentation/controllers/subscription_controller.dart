import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/usecases/collaborator_usecases.dart';
import '../providers/collaborator_providers.dart';

/// Ce que la section « Abonnement » affiche : la grille et mes demandes.
class SubscriptionData extends Equatable {
  const SubscriptionData({required this.plans, required this.subscriptions});

  final List<SubscriptionPlan> plans;

  /// Mes demandes, la plus récente en premier.
  final List<Subscription> subscriptions;

  /// La demande à mettre en avant : celle en attente, sinon l'abonnement
  /// actif, sinon la plus récente.
  Subscription? get current {
    if (subscriptions.isEmpty) return null;
    return subscriptions.where((s) => s.isPending).firstOrNull ??
        subscriptions.where((s) => s.isActive).firstOrNull ??
        subscriptions.first;
  }

  /// Une seule demande à la fois : tant qu'une est en attente, on n'en
  /// propose pas d'autre (règle du serveur).
  bool get canRequest => !subscriptions.any((s) => s.isPending);

  /// Nom lisible d'une formule à partir de son code.
  String planName(String code) =>
      plans.where((p) => p.code == code).firstOrNull?.name ?? code;

  @override
  List<Object?> get props => [plans, subscriptions];
}

/// Contrôleur de la section « Abonnement » de l'espace pro.
class SubscriptionController extends AutoDisposeAsyncNotifier<SubscriptionData> {
  @override
  Future<SubscriptionData> build() => _fetch();

  Future<SubscriptionData> _fetch() async {
    // Les deux appels partent en parallèle.
    final plansFuture = ref.read(getPlansUseCaseProvider).call(const NoParams());
    final subsFuture =
        ref.read(getSubscriptionsUseCaseProvider).call(const NoParams());

    final plans = await plansFuture;
    final subscriptions = await subsFuture;

    final list = [...subscriptions.match((f) => throw f, (v) => v)]
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    return SubscriptionData(
      plans: plans.match((f) => throw f, (v) => v),
      subscriptions: list,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  /// Demande un abonnement, puis recharge la section.
  Future<Either<Failure, Subscription>> request({
    required String plan,
    String? paymentReference,
  }) async {
    final result = await ref.read(requestSubscriptionUseCaseProvider).call(
          RequestSubscriptionParams(
            plan: plan,
            paymentReference: paymentReference,
          ),
        );
    if (result.isRight()) await refresh();
    return result;
  }
}

final subscriptionControllerProvider = AsyncNotifierProvider.autoDispose<
    SubscriptionController, SubscriptionData>(
  SubscriptionController.new,
);
