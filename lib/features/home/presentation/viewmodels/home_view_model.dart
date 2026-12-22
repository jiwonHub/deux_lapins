import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/home/domain/models/home_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final publicHomeContentProvider = FutureProvider<PublicHomeContent?>(
  (ref) => ref.watch(homeRepositoryProvider).getHomeContent(),
);
