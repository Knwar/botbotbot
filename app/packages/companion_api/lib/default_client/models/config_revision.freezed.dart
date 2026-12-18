// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'config_revision.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConfigRevision {


/// Create a copy of ConfigRevision
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfigRevisionCopyWith<ConfigRevision> get copyWith => _$ConfigRevisionCopyWithImpl<ConfigRevision>(this as ConfigRevision, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConfigRevision;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfigRevision&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&(identical(other.yaml, _this.yaml) || other.yaml == _this.yaml)&&(identical(other.savedAt, _this.savedAt) || other.savedAt == _this.savedAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ConfigRevision;
  return Object.hash(runtimeType,_this.id,_this.bot,_this.yaml,_this.savedAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ConfigRevision;
  return 'ConfigRevision(id: ${_this.id}, bot: ${_this.bot}, yaml: ${_this.yaml}, savedAt: ${_this.savedAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ConfigRevisionCopyWith<$Res>  {
  factory $ConfigRevisionCopyWith(ConfigRevision value, $Res Function(ConfigRevision) _then) = _$ConfigRevisionCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigRevision._read_id, toJson: ConfigRevision._write_id) int id,@JsonKey(required: true, disallowNullValue: true) String bot,@JsonKey(required: true, disallowNullValue: true) String yaml,@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigRevision._read_savedAt, toJson: ConfigRevision._write_savedAt) DateTime savedAt,@JsonKey(readValue: ConfigRevision._extras, fromJson: ConfigRevision._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ConfigRevisionCopyWithImpl<$Res>
    implements $ConfigRevisionCopyWith<$Res> {
  _$ConfigRevisionCopyWithImpl(this._self, this._then);

  final ConfigRevision _self;
  final $Res Function(ConfigRevision) _then;

/// Create a copy of ConfigRevision
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bot = null,Object? yaml = null,Object? savedAt = null,Object? additionalProperties = null,}) {
  return _then(ConfigRevision(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,bot: null == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as String,yaml: null == yaml ? _self.yaml : yaml // ignore: cast_nullable_to_non_nullable
as String,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfigRevision].
extension ConfigRevisionPatterns on ConfigRevision {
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
