// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plugin.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Plugin {


/// Create a copy of Plugin
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginCopyWith<Plugin> get copyWith => _$PluginCopyWithImpl<Plugin>(this as Plugin, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Plugin;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Plugin&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.source, _this.source) || other.source == _this.source)&&const DeepCollectionEquality().equals(other.enabledFor, _this.enabledFor)&&(identical(other.needsAuth, _this.needsAuth) || other.needsAuth == _this.needsAuth)&&(identical(other.canRemove, _this.canRemove) || other.canRemove == _this.canRemove)&&(identical(other.canUpdate, _this.canUpdate) || other.canUpdate == _this.canUpdate)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Plugin;
  return Object.hash(runtimeType,_this.name,_this.description,_this.version,_this.source,const DeepCollectionEquality().hash(_this.enabledFor),_this.needsAuth,_this.canRemove,_this.canUpdate,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Plugin;
  return 'Plugin(name: ${_this.name}, description: ${_this.description}, version: ${_this.version}, source: ${_this.source}, enabledFor: ${_this.enabledFor}, needsAuth: ${_this.needsAuth}, canRemove: ${_this.canRemove}, canUpdate: ${_this.canUpdate}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PluginCopyWith<$Res>  {
  factory $PluginCopyWith(Plugin value, $Res Function(Plugin) _then) = _$PluginCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true) String? version,@JsonKey(required: true) String? source,@JsonKey(required: true, disallowNullValue: true) List<String> enabledFor,@JsonKey(required: true, disallowNullValue: true) bool needsAuth,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canRemove,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? canUpdate,@JsonKey(readValue: Plugin._extras, fromJson: Plugin._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PluginCopyWithImpl<$Res>
    implements $PluginCopyWith<$Res> {
  _$PluginCopyWithImpl(this._self, this._then);

  final Plugin _self;
  final $Res Function(Plugin) _then;

/// Create a copy of Plugin
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? description = null,Object? version = freezed,Object? source = freezed,Object? enabledFor = null,Object? needsAuth = null,Object? canRemove = freezed,Object? canUpdate = freezed,Object? additionalProperties = null,}) {
  return _then(Plugin(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,enabledFor: null == enabledFor ? _self.enabledFor : enabledFor // ignore: cast_nullable_to_non_nullable
as List<String>,needsAuth: null == needsAuth ? _self.needsAuth : needsAuth // ignore: cast_nullable_to_non_nullable
as bool,canRemove: freezed == canRemove ? _self.canRemove : canRemove // ignore: cast_nullable_to_non_nullable
as bool?,canUpdate: freezed == canUpdate ? _self.canUpdate : canUpdate // ignore: cast_nullable_to_non_nullable
as bool?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Plugin].
extension PluginPatterns on Plugin {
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
