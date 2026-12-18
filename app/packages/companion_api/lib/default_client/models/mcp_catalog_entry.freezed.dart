// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_catalog_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$McpCatalogEntry {


/// Create a copy of McpCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpCatalogEntryCopyWith<McpCatalogEntry> get copyWith => _$McpCatalogEntryCopyWithImpl<McpCatalogEntry>(this as McpCatalogEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as McpCatalogEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpCatalogEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.transport, _this.transport) || other.transport == _this.transport)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.auth, _this.auth) || other.auth == _this.auth)&&(identical(other.docsUrl, _this.docsUrl) || other.docsUrl == _this.docsUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as McpCatalogEntry;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.transport,_this.url,_this.auth,_this.docsUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as McpCatalogEntry;
  return 'McpCatalogEntry(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, transport: ${_this.transport}, url: ${_this.url}, auth: ${_this.auth}, docsUrl: ${_this.docsUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $McpCatalogEntryCopyWith<$Res>  {
  factory $McpCatalogEntryCopyWith(McpCatalogEntry value, $Res Function(McpCatalogEntry) _then) = _$McpCatalogEntryCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true, fromJson: McpCatalogEntry._read_transport, toJson: McpCatalogEntry._write_transport) McpCatalogEntryTransport transport,@JsonKey(required: true) String? url,@JsonKey(required: true, disallowNullValue: true, fromJson: McpCatalogEntry._read_auth, toJson: McpCatalogEntry._write_auth) McpCatalogEntryAuth auth,@JsonKey(required: true) String? docsUrl,@JsonKey(readValue: McpCatalogEntry._extras, fromJson: McpCatalogEntry._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$McpCatalogEntryCopyWithImpl<$Res>
    implements $McpCatalogEntryCopyWith<$Res> {
  _$McpCatalogEntryCopyWithImpl(this._self, this._then);

  final McpCatalogEntry _self;
  final $Res Function(McpCatalogEntry) _then;

/// Create a copy of McpCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? transport = null,Object? url = freezed,Object? auth = null,Object? docsUrl = freezed,Object? additionalProperties = null,}) {
  return _then(McpCatalogEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,transport: null == transport ? _self.transport : transport // ignore: cast_nullable_to_non_nullable
as McpCatalogEntryTransport,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,auth: null == auth ? _self.auth : auth // ignore: cast_nullable_to_non_nullable
as McpCatalogEntryAuth,docsUrl: freezed == docsUrl ? _self.docsUrl : docsUrl // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [McpCatalogEntry].
extension McpCatalogEntryPatterns on McpCatalogEntry {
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
