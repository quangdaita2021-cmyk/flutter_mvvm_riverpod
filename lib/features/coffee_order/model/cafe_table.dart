import 'package:freezed_annotation/freezed_annotation.dart';

part 'cafe_table.freezed.dart';
part 'cafe_table.g.dart';

@freezed
abstract class CafeTable with _$CafeTable {
  const factory CafeTable({
    required int number,

    /// Null while the table goes by its number.
    String? name,
  }) = _CafeTable;

  factory CafeTable.fromJson(Map<String, dynamic> json) =>
      _$CafeTableFromJson(json);
}
