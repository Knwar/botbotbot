// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plugin_installed.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PluginInstalled {


/// Create a copy of PluginInstalled
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginInstalledCopyWith<PluginInstalled> get copyWith => _$PluginInstalledCopyWithImpl<PluginInstalled>(this as PluginInstalled, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PluginInstalled;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstalled&&(identical(other.ok, _this.ok) || other.ok == _this.ok)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.restartRequired, _this.restartRequired) || other.restartRequired == _this.restartRequired)&&const DeepCollectionEquality().equals(other.missingEnv, _this.missingEnv)&&const DeepCollectionEquality().equals(other.warnings, _this.warnings)&&(identical(other.error, _this.error) || other.error == _this.error)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PluginInstalled;
  return Object.hash(runtimeType,_this.ok,_this.name,_this.enabled,_this.restartRequired,const DeepCollectionEquality().hash(_this.missingEnv),const DeepCollectionEquality().hash(_this.warnings),_this.error,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PluginInstalled;
  return 'PluginInstalled(ok: ${_this.ok}, name: ${_this.name}, enabled: ${_this.enabled}, restartRequired: ${_this.restartRequired}, missingEnv: ${_this.missingEnv}, warnings: ${_this.warnings}, error: ${_this.error}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PluginInstalledCopyWith<$Res>  {
  factory $PluginInstalledCopyWith(PluginInstalled value, $Res Function(PluginInstalled) _then) = _$PluginInstalledCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool ok,@JsonKey(required: true) String? name,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true) bool restartRequired,@JsonKey(required: true, disallowNullValue: true) List<String> missingEnv,@JsonKey(required: true, disallowNullValue: true) List<String> warnings,@JsonKey(required: true) String? error,@JsonKey(readValue: PluginInstalled._extras, fromJson: PluginInstalled._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PluginInstalledCopyWithImpl<$Res>
    implements $PluginInstalledCopyWith<$Res> {
  _$PluginInstalledCopyWithImpl(this._self, this._then);

  final PluginInstalled _self;
  final $Res Function(PluginInstalled) _then;

/// Create a copy of PluginInstalled
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? name = freezed,Object? enabled = null,Object? restartRequired = null,Object? missingEnv = null,Object? warnings = null,Object? error = freezed,Object? additionalProperties = null,}) {
  return _then(PluginInstalled(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,restartRequired: null == restartRequired ? _self.restartRequired : restartRequired // ignore: cast_nullable_to_non_nullable
as bool,missingEnv: null == missingEnv ? _self.missingEnv : missingEnv // ignore: cast_nullable_to_non_nullable
as List<String>,warnings: null == warnings ? _self.warnings : warnings // ignore: cast_nullable_to_non_nullable
as List<String>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PluginInstalled].
extension PluginInstalledPatterns on PluginInstalled {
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
