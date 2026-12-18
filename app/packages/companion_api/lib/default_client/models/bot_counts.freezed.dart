// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_counts.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotCounts {


/// Create a copy of BotCounts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotCountsCopyWith<BotCounts> get copyWith => _$BotCountsCopyWithImpl<BotCounts>(this as BotCounts, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotCounts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotCounts&&(identical(other.tasks, _this.tasks) || other.tasks == _this.tasks)&&(identical(other.threads, _this.threads) || other.threads == _this.threads)&&(identical(other.memories, _this.memories) || other.memories == _this.memories)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as BotCounts;
  return Object.hash(runtimeType,_this.tasks,_this.threads,_this.memories,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as BotCounts;
  return 'BotCounts(tasks: ${_this.tasks}, threads: ${_this.threads}, memories: ${_this.memories}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $BotCountsCopyWith<$Res>  {
  factory $BotCountsCopyWith(BotCounts value, $Res Function(BotCounts) _then) = _$BotCountsCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: BotCounts._read_tasks, toJson: BotCounts._write_tasks) int tasks,@JsonKey(required: true, disallowNullValue: true, fromJson: BotCounts._read_threads, toJson: BotCounts._write_threads) int threads,@JsonKey(required: true, disallowNullValue: true, fromJson: BotCounts._read_memories, toJson: BotCounts._write_memories) int memories,@JsonKey(readValue: BotCounts._extras, fromJson: BotCounts._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$BotCountsCopyWithImpl<$Res>
    implements $BotCountsCopyWith<$Res> {
  _$BotCountsCopyWithImpl(this._self, this._then);

  final BotCounts _self;
  final $Res Function(BotCounts) _then;

/// Create a copy of BotCounts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tasks = null,Object? threads = null,Object? memories = null,Object? additionalProperties = null,}) {
  return _then(BotCounts(
tasks: null == tasks ? _self.tasks : tasks // ignore: cast_nullable_to_non_nullable
as int,threads: null == threads ? _self.threads : threads // ignore: cast_nullable_to_non_nullable
as int,memories: null == memories ? _self.memories : memories // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [BotCounts].
extension BotCountsPatterns on BotCounts {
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
