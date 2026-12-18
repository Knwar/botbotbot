// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_tool_filter.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$McpToolFilter {


/// Create a copy of McpToolFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpToolFilterCopyWith<McpToolFilter> get copyWith => _$McpToolFilterCopyWithImpl<McpToolFilter>(this as McpToolFilter, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as McpToolFilter;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpToolFilter&&const DeepCollectionEquality().equals(other.include, _this.include)&&const DeepCollectionEquality().equals(other.exclude, _this.exclude)&&const DeepCollectionEquality().equals(other.bots, _this.bots));
}


@override
int get hashCode {
  final _this = this as McpToolFilter;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.include),const DeepCollectionEquality().hash(_this.exclude),const DeepCollectionEquality().hash(_this.bots));
}

@override
String toString() {
  final _this = this as McpToolFilter;
  return 'McpToolFilter(include: ${_this.include}, exclude: ${_this.exclude}, bots: ${_this.bots})';
}


}

/// @nodoc
abstract mixin class $McpToolFilterCopyWith<$Res>  {
  factory $McpToolFilterCopyWith(McpToolFilter value, $Res Function(McpToolFilter) _then) = _$McpToolFilterCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeIfNull: false) List<String>? include,@JsonKey(includeIfNull: false) List<String>? exclude,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? bots
});




}
/// @nodoc
class _$McpToolFilterCopyWithImpl<$Res>
    implements $McpToolFilterCopyWith<$Res> {
  _$McpToolFilterCopyWithImpl(this._self, this._then);

  final McpToolFilter _self;
  final $Res Function(McpToolFilter) _then;

/// Create a copy of McpToolFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? include = freezed,Object? exclude = freezed,Object? bots = freezed,}) {
  return _then(McpToolFilter(
include: freezed == include ? _self.include : include // ignore: cast_nullable_to_non_nullable
as List<String>?,exclude: freezed == exclude ? _self.exclude : exclude // ignore: cast_nullable_to_non_nullable
as List<String>?,bots: freezed == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [McpToolFilter].
extension McpToolFilterPatterns on McpToolFilter {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({required TResult orElse(),}){
final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({required TResult orElse(),}) {final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  return null;

}
}

}

// dart format on
