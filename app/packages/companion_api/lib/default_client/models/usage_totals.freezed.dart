// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'usage_totals.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UsageTotals {


/// Create a copy of UsageTotals
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UsageTotalsCopyWith<UsageTotals> get copyWith => _$UsageTotalsCopyWithImpl<UsageTotals>(this as UsageTotals, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UsageTotals;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UsageTotals&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens)&&(identical(other.cacheReadTokens, _this.cacheReadTokens) || other.cacheReadTokens == _this.cacheReadTokens)&&(identical(other.reasoningTokens, _this.reasoningTokens) || other.reasoningTokens == _this.reasoningTokens)&&(identical(other.costUsd, _this.costUsd) || other.costUsd == _this.costUsd)&&(identical(other.actualCostUsd, _this.actualCostUsd) || other.actualCostUsd == _this.actualCostUsd)&&(identical(other.chats, _this.chats) || other.chats == _this.chats)&&(identical(other.modelCalls, _this.modelCalls) || other.modelCalls == _this.modelCalls)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UsageTotals;
  return Object.hash(runtimeType,_this.inputTokens,_this.outputTokens,_this.cacheReadTokens,_this.reasoningTokens,_this.costUsd,_this.actualCostUsd,_this.chats,_this.modelCalls,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UsageTotals;
  return 'UsageTotals(inputTokens: ${_this.inputTokens}, outputTokens: ${_this.outputTokens}, cacheReadTokens: ${_this.cacheReadTokens}, reasoningTokens: ${_this.reasoningTokens}, costUsd: ${_this.costUsd}, actualCostUsd: ${_this.actualCostUsd}, chats: ${_this.chats}, modelCalls: ${_this.modelCalls}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UsageTotalsCopyWith<$Res>  {
  factory $UsageTotalsCopyWith(UsageTotals value, $Res Function(UsageTotals) _then) = _$UsageTotalsCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_inputTokens, toJson: UsageTotals._write_inputTokens) int inputTokens,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_outputTokens, toJson: UsageTotals._write_outputTokens) int outputTokens,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_cacheReadTokens, toJson: UsageTotals._write_cacheReadTokens) int cacheReadTokens,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_reasoningTokens, toJson: UsageTotals._write_reasoningTokens) int reasoningTokens,@JsonKey(required: true, disallowNullValue: true) num costUsd,@JsonKey(required: true, disallowNullValue: true) num actualCostUsd,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_chats, toJson: UsageTotals._write_chats) int chats,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageTotals._read_modelCalls, toJson: UsageTotals._write_modelCalls) int modelCalls,@JsonKey(readValue: UsageTotals._extras, fromJson: UsageTotals._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UsageTotalsCopyWithImpl<$Res>
    implements $UsageTotalsCopyWith<$Res> {
  _$UsageTotalsCopyWithImpl(this._self, this._then);

  final UsageTotals _self;
  final $Res Function(UsageTotals) _then;

/// Create a copy of UsageTotals
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inputTokens = null,Object? outputTokens = null,Object? cacheReadTokens = null,Object? reasoningTokens = null,Object? costUsd = null,Object? actualCostUsd = null,Object? chats = null,Object? modelCalls = null,Object? additionalProperties = null,}) {
  return _then(UsageTotals(
inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,cacheReadTokens: null == cacheReadTokens ? _self.cacheReadTokens : cacheReadTokens // ignore: cast_nullable_to_non_nullable
as int,reasoningTokens: null == reasoningTokens ? _self.reasoningTokens : reasoningTokens // ignore: cast_nullable_to_non_nullable
as int,costUsd: null == costUsd ? _self.costUsd : costUsd // ignore: cast_nullable_to_non_nullable
as num,actualCostUsd: null == actualCostUsd ? _self.actualCostUsd : actualCostUsd // ignore: cast_nullable_to_non_nullable
as num,chats: null == chats ? _self.chats : chats // ignore: cast_nullable_to_non_nullable
as int,modelCalls: null == modelCalls ? _self.modelCalls : modelCalls // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UsageTotals].
extension UsageTotalsPatterns on UsageTotals {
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
