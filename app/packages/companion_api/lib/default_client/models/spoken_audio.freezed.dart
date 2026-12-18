// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'spoken_audio.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SpokenAudio {


/// Create a copy of SpokenAudio
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpokenAudioCopyWith<SpokenAudio> get copyWith => _$SpokenAudioCopyWithImpl<SpokenAudio>(this as SpokenAudio, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SpokenAudio;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SpokenAudio&&(identical(other.audio, _this.audio) || other.audio == _this.audio)&&(identical(other.mimeType, _this.mimeType) || other.mimeType == _this.mimeType));
}


@override
int get hashCode {
  final _this = this as SpokenAudio;
  return Object.hash(runtimeType,_this.audio,_this.mimeType);
}

@override
String toString() {
  final _this = this as SpokenAudio;
  return 'SpokenAudio(audio: ${_this.audio}, mimeType: ${_this.mimeType})';
}


}

/// @nodoc
abstract mixin class $SpokenAudioCopyWith<$Res>  {
  factory $SpokenAudioCopyWith(SpokenAudio value, $Res Function(SpokenAudio) _then) = _$SpokenAudioCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String audio,@JsonKey(required: true, disallowNullValue: true) String mimeType
});




}
/// @nodoc
class _$SpokenAudioCopyWithImpl<$Res>
    implements $SpokenAudioCopyWith<$Res> {
  _$SpokenAudioCopyWithImpl(this._self, this._then);

  final SpokenAudio _self;
  final $Res Function(SpokenAudio) _then;

/// Create a copy of SpokenAudio
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? audio = null,Object? mimeType = null,}) {
  return _then(SpokenAudio(
audio: null == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as String,mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SpokenAudio].
extension SpokenAudioPatterns on SpokenAudio {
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
