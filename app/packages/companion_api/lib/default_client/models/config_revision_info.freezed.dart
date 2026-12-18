// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'config_revision_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConfigRevisionInfo {


/// Create a copy of ConfigRevisionInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfigRevisionInfoCopyWith<ConfigRevisionInfo> get copyWith => _$ConfigRevisionInfoCopyWithImpl<ConfigRevisionInfo>(this as ConfigRevisionInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConfigRevisionInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfigRevisionInfo&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.savedAt, _this.savedAt) || other.savedAt == _this.savedAt)&&(identical(other.size, _this.size) || other.size == _this.size)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ConfigRevisionInfo;
  return Object.hash(runtimeType,_this.id,_this.savedAt,_this.size,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ConfigRevisionInfo;
  return 'ConfigRevisionInfo(id: ${_this.id}, savedAt: ${_this.savedAt}, size: ${_this.size}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ConfigRevisionInfoCopyWith<$Res>  {
  factory $ConfigRevisionInfoCopyWith(ConfigRevisionInfo value, $Res Function(ConfigRevisionInfo) _then) = _$ConfigRevisionInfoCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigRevisionInfo._read_id, toJson: ConfigRevisionInfo._write_id) int id,@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigRevisionInfo._read_savedAt, toJson: ConfigRevisionInfo._write_savedAt) DateTime savedAt,@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigRevisionInfo._read_size, toJson: ConfigRevisionInfo._write_size) int size,@JsonKey(readValue: ConfigRevisionInfo._extras, fromJson: ConfigRevisionInfo._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ConfigRevisionInfoCopyWithImpl<$Res>
    implements $ConfigRevisionInfoCopyWith<$Res> {
  _$ConfigRevisionInfoCopyWithImpl(this._self, this._then);

  final ConfigRevisionInfo _self;
  final $Res Function(ConfigRevisionInfo) _then;

/// Create a copy of ConfigRevisionInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? savedAt = null,Object? size = null,Object? additionalProperties = null,}) {
  return _then(ConfigRevisionInfo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as DateTime,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfigRevisionInfo].
extension ConfigRevisionInfoPatterns on ConfigRevisionInfo {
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
