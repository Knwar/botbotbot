// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'config_file_saved.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConfigFileSaved {


/// Create a copy of ConfigFileSaved
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfigFileSavedCopyWith<ConfigFileSaved> get copyWith => _$ConfigFileSavedCopyWithImpl<ConfigFileSaved>(this as ConfigFileSaved, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConfigFileSaved;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfigFileSaved&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&(identical(other.yaml, _this.yaml) || other.yaml == _this.yaml)&&(identical(other.maskedSecrets, _this.maskedSecrets) || other.maskedSecrets == _this.maskedSecrets)&&const DeepCollectionEquality().equals(other.issues, _this.issues)&&(identical(other.restarted, _this.restarted) || other.restarted == _this.restarted)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ConfigFileSaved;
  return Object.hash(runtimeType,_this.bot,_this.yaml,_this.maskedSecrets,const DeepCollectionEquality().hash(_this.issues),_this.restarted,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ConfigFileSaved;
  return 'ConfigFileSaved(bot: ${_this.bot}, yaml: ${_this.yaml}, maskedSecrets: ${_this.maskedSecrets}, issues: ${_this.issues}, restarted: ${_this.restarted}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ConfigFileSavedCopyWith<$Res>  {
  factory $ConfigFileSavedCopyWith(ConfigFileSaved value, $Res Function(ConfigFileSaved) _then) = _$ConfigFileSavedCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String bot,@JsonKey(required: true, disallowNullValue: true) String yaml,@JsonKey(required: true, disallowNullValue: true, fromJson: ConfigFileSaved._read_maskedSecrets, toJson: ConfigFileSaved._write_maskedSecrets) int maskedSecrets,@JsonKey(required: true, disallowNullValue: true) List<ConfigIssue> issues,@JsonKey(required: true, disallowNullValue: true) bool restarted,@JsonKey(readValue: ConfigFileSaved._extras, fromJson: ConfigFileSaved._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ConfigFileSavedCopyWithImpl<$Res>
    implements $ConfigFileSavedCopyWith<$Res> {
  _$ConfigFileSavedCopyWithImpl(this._self, this._then);

  final ConfigFileSaved _self;
  final $Res Function(ConfigFileSaved) _then;

/// Create a copy of ConfigFileSaved
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bot = null,Object? yaml = null,Object? maskedSecrets = null,Object? issues = null,Object? restarted = null,Object? additionalProperties = null,}) {
  return _then(ConfigFileSaved(
bot: null == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as String,yaml: null == yaml ? _self.yaml : yaml // ignore: cast_nullable_to_non_nullable
as String,maskedSecrets: null == maskedSecrets ? _self.maskedSecrets : maskedSecrets // ignore: cast_nullable_to_non_nullable
as int,issues: null == issues ? _self.issues : issues // ignore: cast_nullable_to_non_nullable
as List<ConfigIssue>,restarted: null == restarted ? _self.restarted : restarted // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfigFileSaved].
extension ConfigFileSavedPatterns on ConfigFileSaved {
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
