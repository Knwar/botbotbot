// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'usage_day.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UsageDay {


/// Create a copy of UsageDay
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UsageDayCopyWith<UsageDay> get copyWith => _$UsageDayCopyWithImpl<UsageDay>(this as UsageDay, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UsageDay;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UsageDay&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens)&&(identical(other.costUsd, _this.costUsd) || other.costUsd == _this.costUsd)&&(identical(other.chats, _this.chats) || other.chats == _this.chats)&&(identical(other.modelCalls, _this.modelCalls) || other.modelCalls == _this.modelCalls)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UsageDay;
  return Object.hash(runtimeType,_this.day,_this.inputTokens,_this.outputTokens,_this.costUsd,_this.chats,_this.modelCalls,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UsageDay;
  return 'UsageDay(day: ${_this.day}, inputTokens: ${_this.inputTokens}, outputTokens: ${_this.outputTokens}, costUsd: ${_this.costUsd}, chats: ${_this.chats}, modelCalls: ${_this.modelCalls}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UsageDayCopyWith<$Res>  {
  factory $UsageDayCopyWith(UsageDay value, $Res Function(UsageDay) _then) = _$UsageDayCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String day,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageDay._read_inputTokens, toJson: UsageDay._write_inputTokens) int inputTokens,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageDay._read_outputTokens, toJson: UsageDay._write_outputTokens) int outputTokens,@JsonKey(required: true, disallowNullValue: true) num costUsd,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageDay._read_chats, toJson: UsageDay._write_chats) int chats,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageDay._read_modelCalls, toJson: UsageDay._write_modelCalls) int modelCalls,@JsonKey(readValue: UsageDay._extras, fromJson: UsageDay._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UsageDayCopyWithImpl<$Res>
    implements $UsageDayCopyWith<$Res> {
  _$UsageDayCopyWithImpl(this._self, this._then);

  final UsageDay _self;
  final $Res Function(UsageDay) _then;

/// Create a copy of UsageDay
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? day = null,Object? inputTokens = null,Object? outputTokens = null,Object? costUsd = null,Object? chats = null,Object? modelCalls = null,Object? additionalProperties = null,}) {
  return _then(UsageDay(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,costUsd: null == costUsd ? _self.costUsd : costUsd // ignore: cast_nullable_to_non_nullable
as num,chats: null == chats ? _self.chats : chats // ignore: cast_nullable_to_non_nullable
as int,modelCalls: null == modelCalls ? _self.modelCalls : modelCalls // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UsageDay].
extension UsageDayPatterns on UsageDay {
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
