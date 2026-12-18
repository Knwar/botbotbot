// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_voice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotVoice {


/// Create a copy of BotVoice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotVoiceCopyWith<BotVoice> get copyWith => _$BotVoiceCopyWithImpl<BotVoice>(this as BotVoice, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotVoice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotVoice&&(identical(other.speechToText, _this.speechToText) || other.speechToText == _this.speechToText)&&(identical(other.readAloud, _this.readAloud) || other.readAloud == _this.readAloud));
}


@override
int get hashCode {
  final _this = this as BotVoice;
  return Object.hash(runtimeType,_this.speechToText,_this.readAloud);
}

@override
String toString() {
  final _this = this as BotVoice;
  return 'BotVoice(speechToText: ${_this.speechToText}, readAloud: ${_this.readAloud})';
}


}

/// @nodoc
abstract mixin class $BotVoiceCopyWith<$Res>  {
  factory $BotVoiceCopyWith(BotVoice value, $Res Function(BotVoice) _then) = _$BotVoiceCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) VoiceDirection speechToText,@JsonKey(required: true, disallowNullValue: true) VoiceDirection readAloud
});


$VoiceDirectionCopyWith<$Res> get speechToText;$VoiceDirectionCopyWith<$Res> get readAloud;

}
/// @nodoc
class _$BotVoiceCopyWithImpl<$Res>
    implements $BotVoiceCopyWith<$Res> {
  _$BotVoiceCopyWithImpl(this._self, this._then);

  final BotVoice _self;
  final $Res Function(BotVoice) _then;

/// Create a copy of BotVoice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? speechToText = null,Object? readAloud = null,}) {
  return _then(BotVoice(
speechToText: null == speechToText ? _self.speechToText : speechToText // ignore: cast_nullable_to_non_nullable
as VoiceDirection,readAloud: null == readAloud ? _self.readAloud : readAloud // ignore: cast_nullable_to_non_nullable
as VoiceDirection,
  ));
}
/// Create a copy of BotVoice
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VoiceDirectionCopyWith<$Res> get speechToText {
  
  return $VoiceDirectionCopyWith<$Res>(_self.speechToText, (value) {
    return _then(_self.copyWith(speechToText: value));
  });
}/// Create a copy of BotVoice
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VoiceDirectionCopyWith<$Res> get readAloud {
  
  return $VoiceDirectionCopyWith<$Res>(_self.readAloud, (value) {
    return _then(_self.copyWith(readAloud: value));
  });
}
}


/// Adds pattern-matching-related methods to [BotVoice].
extension BotVoicePatterns on BotVoice {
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
