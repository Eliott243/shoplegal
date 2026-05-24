import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'empty_state.dart';

class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.errorBuilder,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final Widget? loading;
  final Widget Function(Object error)? errorBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () =>
          loading ?? const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      error: (e, _) =>
          errorBuilder?.call(e) ??
          EmptyState(
            title: 'Something went wrong',
            description: e.toString(),
            icon: Icons.error_outline_rounded,
          ),
      data: builder,
    );
  }
}
