import 'package:equatable/equatable.dart';

import 'category_state.dart';

sealed class CategoryEvent extends Equatable {
  const CategoryEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CategoryLoadRequested extends CategoryEvent {
  const CategoryLoadRequested();
}

final class DifficultyFilterChanged extends CategoryEvent {
  const DifficultyFilterChanged(this.filter);

  final DifficultyFilter filter;

  @override
  List<Object?> get props => <Object?>[filter];
}
