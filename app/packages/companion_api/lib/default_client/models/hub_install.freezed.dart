// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hub_install.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HubInstall {


/// Create a copy of HubInstall
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HubInstallCopyWith<HubInstall> get copyWith => _$HubInstallCopyWithImpl<HubInstall>(this as HubInstall, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HubInstall;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HubInstall&&(identical(other.identifier, _this.identifier) || other.identifier == _this.identifier)&&const DeepCollectionEquality().equals(other.bots, _this.bots));
}


@override
int get hashCode {
  final _this = this as HubInstall;
  return Object.hash(runtimeType,_this.identifier,const DeepCollectionEquality().hash(_this.bots));
}

@override
String toString() {
  final _this = this as HubInstall;
  return 'HubInstall(identifier: ${_this.identifier}, bots: ${_this.bots})';
}


}

/// @nodoc
abstract mixin class $HubInstallCopyWith<$Res>  {
  factory $HubInstallCopyWith(HubInstall value, $Res Function(HubInstall) _then) = _$HubInstallCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String identifier,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? bots
});




}
/// @nodoc
class _$HubInstallCopyWithImpl<$Res>
    implements $HubInstallCopyWith<$Res> {
  _$HubInstallCopyWithImpl(this._self, this._then);

  final HubInstall _self;
  final $Res Function(HubInstall) _then;

/// Create a copy of HubInstall
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identifier = null,Object? bots = freezed,}) {
  return _then(HubInstall(
identifier: null == identifier ? _self.identifier : identifier // ignore: cast_nullable_to_non_nullable
as String,bots: freezed == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [HubInstall].
extension HubInstallPatterns on HubInstall {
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
