import 'package:deux_lapins/features/home/domain/models/home_content.dart';

abstract class HomeRepository {
  Future<PublicHomeContent?> getHomeContent();
}
