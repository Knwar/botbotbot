// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_server.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$McpServer {


/// Create a copy of McpServer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerCopyWith<McpServer> get copyWith => _$McpServerCopyWithImpl<McpServer>(this as McpServer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as McpServer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServer&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.transport, _this.transport) || other.transport == _this.transport)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.enabledFor, _this.enabledFor)&&const DeepCollectionEquality().equals(other.installedFor, _this.installedFor)&&(identical(other.tools, _this.tools) || other.tools == _this.tools)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.auth, _this.auth) || other.auth == _this.auth)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.plugin, _this.plugin) || other.plugin == _this.plugin)&&const DeepCollectionEquality().equals(other.toolsInclude, _this.toolsInclude)&&const DeepCollectionEquality().equals(other.toolsExclude, _this.toolsExclude)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as McpServer;
  return Object.hash(runtimeType,_this.name,_this.transport,_this.description,const DeepCollectionEquality().hash(_this.enabledFor),const DeepCollectionEquality().hash(_this.installedFor),_this.tools,_this.url,_this.command,_this.auth,_this.source,_this.plugin,const DeepCollectionEquality().hash(_this.toolsInclude),const DeepCollectionEquality().hash(_this.toolsExclude),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as McpServer;
  return 'McpServer(name: ${_this.name}, transport: ${_this.transport}, description: ${_this.description}, enabledFor: ${_this.enabledFor}, installedFor: ${_this.installedFor}, tools: ${_this.tools}, url: ${_this.url}, command: ${_this.command}, auth: ${_this.auth}, source: ${_this.source}, plugin: ${_this.plugin}, toolsInclude: ${_this.toolsInclude}, toolsExclude: ${_this.toolsExclude}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $McpServerCopyWith<$Res>  {
  factory $McpServerCopyWith(McpServer value, $Res Function(McpServer) _then) = _$McpServerCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true) String? transport,@JsonKey(required: true) String? description,@JsonKey(required: true, disallowNullValue: true) List<String> enabledFor,@JsonKey(required: true, disallowNullValue: true) List<String> installedFor,@JsonKey(required: true, fromJson: McpServer._read_tools, toJson: McpServer._write_tools) int? tools,@JsonKey(includeIfNull: false) String? url,@JsonKey(includeIfNull: false) String? command,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: McpServer._read_auth, toJson: McpServer._write_auth) McpServerAuth? auth,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: McpServer._read_source, toJson: McpServer._write_source) McpServerSource? source,@JsonKey(includeIfNull: false) String? plugin,@JsonKey(includeIfNull: false) List<String>? toolsInclude,@JsonKey(includeIfNull: false) List<String>? toolsExclude,@JsonKey(readValue: McpServer._extras, fromJson: McpServer._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$McpServerCopyWithImpl<$Res>
    implements $McpServerCopyWith<$Res> {
  _$McpServerCopyWithImpl(this._self, this._then);

  final McpServer _self;
  final $Res Function(McpServer) _then;

/// Create a copy of McpServer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? transport = freezed,Object? description = freezed,Object? enabledFor = null,Object? installedFor = null,Object? tools = freezed,Object? url = freezed,Object? command = freezed,Object? auth = freezed,Object? source = freezed,Object? plugin = freezed,Object? toolsInclude = freezed,Object? toolsExclude = freezed,Object? additionalProperties = null,}) {
  return _then(McpServer(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,transport: freezed == transport ? _self.transport : transport // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,enabledFor: null == enabledFor ? _self.enabledFor : enabledFor // ignore: cast_nullable_to_non_nullable
as List<String>,installedFor: null == installedFor ? _self.installedFor : installedFor // ignore: cast_nullable_to_non_nullable
as List<String>,tools: freezed == tools ? _self.tools : tools // ignore: cast_nullable_to_non_nullable
as int?,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,auth: freezed == auth ? _self.auth : auth // ignore: cast_nullable_to_non_nullable
as McpServerAuth?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as McpServerSource?,plugin: freezed == plugin ? _self.plugin : plugin // ignore: cast_nullable_to_non_nullable
as String?,toolsInclude: freezed == toolsInclude ? _self.toolsInclude : toolsInclude // ignore: cast_nullable_to_non_nullable
as List<String>?,toolsExclude: freezed == toolsExclude ? _self.toolsExclude : toolsExclude // ignore: cast_nullable_to_non_nullable
as List<String>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [McpServer].
extension McpServerPatterns on McpServer {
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
