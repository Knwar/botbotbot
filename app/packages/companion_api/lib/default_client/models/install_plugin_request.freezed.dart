// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'install_plugin_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InstallPluginRequest {


/// Create a copy of InstallPluginRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InstallPluginRequestCopyWith<InstallPluginRequest> get copyWith => _$InstallPluginRequestCopyWithImpl<InstallPluginRequest>(this as InstallPluginRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InstallPluginRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InstallPluginRequest&&(identical(other.catalogName, _this.catalogName) || other.catalogName == _this.catalogName)&&(identical(other.identifier, _this.identifier) || other.identifier == _this.identifier));
}


@override
int get hashCode {
  final _this = this as InstallPluginRequest;
  return Object.hash(runtimeType,_this.catalogName,_this.identifier);
}

@override
String toString() {
  final _this = this as InstallPluginRequest;
  return 'InstallPluginRequest(catalogName: ${_this.catalogName}, identifier: ${_this.identifier})';
}


}

/// @nodoc
abstract mixin class $InstallPluginRequestCopyWith<$Res>  {
  factory $InstallPluginRequestCopyWith(InstallPluginRequest value, $Res Function(InstallPluginRequest) _then) = _$InstallPluginRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? catalogName,@JsonKey(disallowNullValue: true, includeIfNull: false) String? identifier
});




}
/// @nodoc
class _$InstallPluginRequestCopyWithImpl<$Res>
    implements $InstallPluginRequestCopyWith<$Res> {
  _$InstallPluginRequestCopyWithImpl(this._self, this._then);

  final InstallPluginRequest _self;
  final $Res Function(InstallPluginRequest) _then;

/// Create a copy of InstallPluginRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? catalogName = freezed,Object? identifier = freezed,}) {
  return _then(InstallPluginRequest(
catalogName: freezed == catalogName ? _self.catalogName : catalogName // ignore: cast_nullable_to_non_nullable
as String?,identifier: freezed == identifier ? _self.identifier : identifier // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [InstallPluginRequest].
extension InstallPluginRequestPatterns on InstallPluginRequest {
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
