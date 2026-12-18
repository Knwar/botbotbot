// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_server_create.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$McpServerCreate {


/// Create a copy of McpServerCreate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerCreateCopyWith<McpServerCreate> get copyWith => _$McpServerCreateCopyWithImpl<McpServerCreate>(this as McpServerCreate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as McpServerCreate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerCreate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.auth, _this.auth) || other.auth == _this.auth)&&(identical(other.bearerToken, _this.bearerToken) || other.bearerToken == _this.bearerToken)&&(identical(other.command, _this.command) || other.command == _this.command)&&const DeepCollectionEquality().equals(other.args, _this.args)&&const DeepCollectionEquality().equals(other.env, _this.env)&&const DeepCollectionEquality().equals(other.bots, _this.bots));
}


@override
int get hashCode {
  final _this = this as McpServerCreate;
  return Object.hash(runtimeType,_this.name,_this.url,_this.auth,_this.bearerToken,_this.command,const DeepCollectionEquality().hash(_this.args),const DeepCollectionEquality().hash(_this.env),const DeepCollectionEquality().hash(_this.bots));
}

@override
String toString() {
  final _this = this as McpServerCreate;
  return 'McpServerCreate(name: ${_this.name}, url: ${_this.url}, auth: ${_this.auth}, bearerToken: ${_this.bearerToken}, command: ${_this.command}, args: ${_this.args}, env: ${_this.env}, bots: ${_this.bots})';
}


}

/// @nodoc
abstract mixin class $McpServerCreateCopyWith<$Res>  {
  factory $McpServerCreateCopyWith(McpServerCreate value, $Res Function(McpServerCreate) _then) = _$McpServerCreateCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? url,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: McpServerCreate._read_auth, toJson: McpServerCreate._write_auth) McpServerCreateAuth? auth,@JsonKey(disallowNullValue: true, includeIfNull: false) String? bearerToken,@JsonKey(disallowNullValue: true, includeIfNull: false) String? command,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? args,@JsonKey(disallowNullValue: true, includeIfNull: false) Map<String, String>? env,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? bots
});




}
/// @nodoc
class _$McpServerCreateCopyWithImpl<$Res>
    implements $McpServerCreateCopyWith<$Res> {
  _$McpServerCreateCopyWithImpl(this._self, this._then);

  final McpServerCreate _self;
  final $Res Function(McpServerCreate) _then;

/// Create a copy of McpServerCreate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? url = freezed,Object? auth = freezed,Object? bearerToken = freezed,Object? command = freezed,Object? args = freezed,Object? env = freezed,Object? bots = freezed,}) {
  return _then(McpServerCreate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,auth: freezed == auth ? _self.auth : auth // ignore: cast_nullable_to_non_nullable
as McpServerCreateAuth?,bearerToken: freezed == bearerToken ? _self.bearerToken : bearerToken // ignore: cast_nullable_to_non_nullable
as String?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,args: freezed == args ? _self.args : args // ignore: cast_nullable_to_non_nullable
as List<String>?,env: freezed == env ? _self.env : env // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,bots: freezed == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [McpServerCreate].
extension McpServerCreatePatterns on McpServerCreate {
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
