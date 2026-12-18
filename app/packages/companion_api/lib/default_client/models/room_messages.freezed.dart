// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_messages.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RoomMessages {


/// Create a copy of RoomMessages
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoomMessagesCopyWith<RoomMessages> get copyWith => _$RoomMessagesCopyWithImpl<RoomMessages>(this as RoomMessages, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RoomMessages;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoomMessages&&const DeepCollectionEquality().equals(other.messages, _this.messages)&&const DeepCollectionEquality().equals(other.thinking, _this.thinking)&&(identical(other.latestSeq, _this.latestSeq) || other.latestSeq == _this.latestSeq)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as RoomMessages;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.messages),const DeepCollectionEquality().hash(_this.thinking),_this.latestSeq,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as RoomMessages;
  return 'RoomMessages(messages: ${_this.messages}, thinking: ${_this.thinking}, latestSeq: ${_this.latestSeq}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $RoomMessagesCopyWith<$Res>  {
  factory $RoomMessagesCopyWith(RoomMessages value, $Res Function(RoomMessages) _then) = _$RoomMessagesCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) List<RoomMessage> messages,@JsonKey(required: true, disallowNullValue: true) List<String> thinking,@JsonKey(required: true, disallowNullValue: true, fromJson: RoomMessages._read_latestSeq, toJson: RoomMessages._write_latestSeq) int latestSeq,@JsonKey(readValue: RoomMessages._extras, fromJson: RoomMessages._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$RoomMessagesCopyWithImpl<$Res>
    implements $RoomMessagesCopyWith<$Res> {
  _$RoomMessagesCopyWithImpl(this._self, this._then);

  final RoomMessages _self;
  final $Res Function(RoomMessages) _then;

/// Create a copy of RoomMessages
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? messages = null,Object? thinking = null,Object? latestSeq = null,Object? additionalProperties = null,}) {
  return _then(RoomMessages(
messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<RoomMessage>,thinking: null == thinking ? _self.thinking : thinking // ignore: cast_nullable_to_non_nullable
as List<String>,latestSeq: null == latestSeq ? _self.latestSeq : latestSeq // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [RoomMessages].
extension RoomMessagesPatterns on RoomMessages {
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
