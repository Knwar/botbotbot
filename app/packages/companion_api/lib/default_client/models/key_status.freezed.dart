// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'key_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$KeyStatus {


/// Create a copy of KeyStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$KeyStatusCopyWith<KeyStatus> get copyWith => _$KeyStatusCopyWithImpl<KeyStatus>(this as KeyStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as KeyStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KeyStatus&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.isSet, _this.isSet) || other.isSet == _this.isSet)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.advanced, _this.advanced) || other.advanced == _this.advanced)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as KeyStatus;
  return Object.hash(runtimeType,_this.name,_this.isSet,_this.description,_this.provider,_this.url,_this.advanced,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as KeyStatus;
  return 'KeyStatus(name: ${_this.name}, isSet: ${_this.isSet}, description: ${_this.description}, provider: ${_this.provider}, url: ${_this.url}, advanced: ${_this.advanced}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $KeyStatusCopyWith<$Res>  {
  factory $KeyStatusCopyWith(KeyStatus value, $Res Function(KeyStatus) _then) = _$KeyStatusCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) bool isSet,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true) String? provider,@JsonKey(required: true) String? url,@JsonKey(required: true, disallowNullValue: true) bool advanced,@JsonKey(readValue: KeyStatus._extras, fromJson: KeyStatus._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$KeyStatusCopyWithImpl<$Res>
    implements $KeyStatusCopyWith<$Res> {
  _$KeyStatusCopyWithImpl(this._self, this._then);

  final KeyStatus _self;
  final $Res Function(KeyStatus) _then;

/// Create a copy of KeyStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? isSet = null,Object? description = null,Object? provider = freezed,Object? url = freezed,Object? advanced = null,Object? additionalProperties = null,}) {
  return _then(KeyStatus(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isSet: null == isSet ? _self.isSet : isSet // ignore: cast_nullable_to_non_nullable
as bool,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,advanced: null == advanced ? _self.advanced : advanced // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [KeyStatus].
extension KeyStatusPatterns on KeyStatus {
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
