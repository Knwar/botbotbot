// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'usage_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UsageModel {


/// Create a copy of UsageModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UsageModelCopyWith<UsageModel> get copyWith => _$UsageModelCopyWithImpl<UsageModel>(this as UsageModel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UsageModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UsageModel&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&const DeepCollectionEquality().equals(other.botIds, _this.botIds)&&(identical(other.inputTokens, _this.inputTokens) || other.inputTokens == _this.inputTokens)&&(identical(other.outputTokens, _this.outputTokens) || other.outputTokens == _this.outputTokens)&&(identical(other.costUsd, _this.costUsd) || other.costUsd == _this.costUsd)&&(identical(other.actualCostUsd, _this.actualCostUsd) || other.actualCostUsd == _this.actualCostUsd)&&(identical(other.chats, _this.chats) || other.chats == _this.chats)&&(identical(other.modelCalls, _this.modelCalls) || other.modelCalls == _this.modelCalls)&&(identical(other.priced, _this.priced) || other.priced == _this.priced)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as UsageModel;
  return Object.hash(runtimeType,_this.model,_this.provider,const DeepCollectionEquality().hash(_this.botIds),_this.inputTokens,_this.outputTokens,_this.costUsd,_this.actualCostUsd,_this.chats,_this.modelCalls,_this.priced,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as UsageModel;
  return 'UsageModel(model: ${_this.model}, provider: ${_this.provider}, botIds: ${_this.botIds}, inputTokens: ${_this.inputTokens}, outputTokens: ${_this.outputTokens}, costUsd: ${_this.costUsd}, actualCostUsd: ${_this.actualCostUsd}, chats: ${_this.chats}, modelCalls: ${_this.modelCalls}, priced: ${_this.priced}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $UsageModelCopyWith<$Res>  {
  factory $UsageModelCopyWith(UsageModel value, $Res Function(UsageModel) _then) = _$UsageModelCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String model,@JsonKey(required: true, disallowNullValue: true) String provider,@JsonKey(required: true, disallowNullValue: true) List<String> botIds,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageModel._read_inputTokens, toJson: UsageModel._write_inputTokens) int inputTokens,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageModel._read_outputTokens, toJson: UsageModel._write_outputTokens) int outputTokens,@JsonKey(required: true, disallowNullValue: true) num costUsd,@JsonKey(required: true, disallowNullValue: true) num actualCostUsd,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageModel._read_chats, toJson: UsageModel._write_chats) int chats,@JsonKey(required: true, disallowNullValue: true, fromJson: UsageModel._read_modelCalls, toJson: UsageModel._write_modelCalls) int modelCalls,@JsonKey(required: true, disallowNullValue: true) bool priced,@JsonKey(readValue: UsageModel._extras, fromJson: UsageModel._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$UsageModelCopyWithImpl<$Res>
    implements $UsageModelCopyWith<$Res> {
  _$UsageModelCopyWithImpl(this._self, this._then);

  final UsageModel _self;
  final $Res Function(UsageModel) _then;

/// Create a copy of UsageModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = null,Object? provider = null,Object? botIds = null,Object? inputTokens = null,Object? outputTokens = null,Object? costUsd = null,Object? actualCostUsd = null,Object? chats = null,Object? modelCalls = null,Object? priced = null,Object? additionalProperties = null,}) {
  return _then(UsageModel(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String,botIds: null == botIds ? _self.botIds : botIds // ignore: cast_nullable_to_non_nullable
as List<String>,inputTokens: null == inputTokens ? _self.inputTokens : inputTokens // ignore: cast_nullable_to_non_nullable
as int,outputTokens: null == outputTokens ? _self.outputTokens : outputTokens // ignore: cast_nullable_to_non_nullable
as int,costUsd: null == costUsd ? _self.costUsd : costUsd // ignore: cast_nullable_to_non_nullable
as num,actualCostUsd: null == actualCostUsd ? _self.actualCostUsd : actualCostUsd // ignore: cast_nullable_to_non_nullable
as num,chats: null == chats ? _self.chats : chats // ignore: cast_nullable_to_non_nullable
as int,modelCalls: null == modelCalls ? _self.modelCalls : modelCalls // ignore: cast_nullable_to_non_nullable
as int,priced: null == priced ? _self.priced : priced // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [UsageModel].
extension UsageModelPatterns on UsageModel {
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
