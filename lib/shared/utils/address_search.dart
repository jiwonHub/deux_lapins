import 'package:flutter/material.dart';

import 'package:deux_lapins/shared/utils/address_search_result.dart';
import 'package:deux_lapins/shared/utils/address_search_stub.dart'
if (dart.library.js_interop) 'package:deux_lapins/shared/utils/address_search_web.dart'
as implementation;

export 'package:deux_lapins/shared/utils/address_search_result.dart';

Future<AddressSearchResult?> searchKoreanAddress(BuildContext context) {
  return implementation.searchKoreanAddress(context);
}