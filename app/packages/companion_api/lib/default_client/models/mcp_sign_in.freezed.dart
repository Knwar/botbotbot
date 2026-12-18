// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_sign_in.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$McpSignIn {


/// Create a copy of McpSignIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpSignInCopyWith<McpSignIn> get copyWith => _$McpSignInCopyWithImpl<McpSignIn>(this as McpSignIn, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as McpSignIn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpSignIn&&(identical(other.flowId, _this.flowId) || other.flowId == _this.flowId)&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.authorizationUrl, _this.authorizationUrl) || other.authorizationUrl == _this.authorizationUrl)&&(identical(other.error, _this.error) || other.error == _this.error)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as McpSignIn;
  return Object.hash(runtimeType,_this.flowId,_this.bot,_this.status,_this.authorizationUrl,_this.error,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as McpSignIn;
  return 'McpSignIn(flowId: ${_this.flowId}, bot: ${_this.bot}, status: ${_this.status}, authorizationUrl: ${_this.authorizationUrl}, error: ${_this.error}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $McpSignInCopyWith<$Res>  {
  factory $McpSignInCopyWith(McpSignIn value, $Res Function(McpSignIn) _then) = _$McpSignInCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String flowId,@JsonKey(required: true, disallowNullValue: true) String bot,@JsonKey(required: true, disallowNullValue: true, fromJson: McpSignIn._read_status, toJson: McpSignIn._write_status) McpSignInStatus status,@JsonKey(required: true) String? authorizationUrl,@JsonKey(required: true) String? error,@JsonKey(readValue: McpSignIn._extras, fromJson: McpSignIn._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$McpSignInCopyWithImpl<$Res>
    implements $McpSignInCopyWith<$Res> {
  _$McpSignInCopyWithImpl(this._self, this._then);

  final McpSignIn _self;
  final $Res Function(McpSignIn) _then;

/// Create a copy of McpSignIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? flowId = null,Object? bot = null,Object? status = null,Object? authorizationUrl = freezed,Object? error = freezed,Object? additionalProperties = null,}) {
  return _then(McpSignIn(
flowId: null == flowId ? _self.flowId : flowId // ignore: cast_nullable_to_non_nullable
as String,bot: null == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as McpSignInStatus,authorizationUrl: freezed == authorizationUrl ? _self.authorizationUrl : authorizationUrl // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [McpSignIn].
extension McpSignInPatterns on McpSignIn {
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
