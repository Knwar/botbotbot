// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_payload.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushPayload {


/// Create a copy of PushPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushPayloadCopyWith<PushPayload> get copyWith => _$PushPayloadCopyWithImpl<PushPayload>(this as PushPayload, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PushPayload;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushPayload&&(identical(other.v, _this.v) || other.v == _this.v)&&(identical(other.msgId, _this.msgId) || other.msgId == _this.msgId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.messageId, _this.messageId) || other.messageId == _this.messageId)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.inboxItemId, _this.inboxItemId) || other.inboxItemId == _this.inboxItemId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.preview, _this.preview) || other.preview == _this.preview)&&const DeepCollectionEquality().equals(other.actions, _this.actions));
}


@override
int get hashCode {
  final _this = this as PushPayload;
  return Object.hash(runtimeType,_this.v,_this.msgId,_this.kind,_this.botId,_this.messageId,_this.taskId,_this.inboxItemId,_this.runId,_this.expiresAt,_this.preview,const DeepCollectionEquality().hash(_this.actions));
}

@override
String toString() {
  final _this = this as PushPayload;
  return 'PushPayload(v: ${_this.v}, msgId: ${_this.msgId}, kind: ${_this.kind}, botId: ${_this.botId}, messageId: ${_this.messageId}, taskId: ${_this.taskId}, inboxItemId: ${_this.inboxItemId}, runId: ${_this.runId}, expiresAt: ${_this.expiresAt}, preview: ${_this.preview}, actions: ${_this.actions})';
}


}

/// @nodoc
abstract mixin class $PushPayloadCopyWith<$Res>  {
  factory $PushPayloadCopyWith(PushPayload value, $Res Function(PushPayload) _then) = _$PushPayloadCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: PushPayload._read_v, toJson: PushPayload._write_v) PushPayloadV v,@JsonKey(required: true, disallowNullValue: true) String msgId,@JsonKey(required: true, disallowNullValue: true, fromJson: PushPayload._read_kind, toJson: PushPayload._write_kind) PushPayloadKind kind,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: PushPayload._read_messageId, toJson: PushPayload._write_messageId) int? messageId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? taskId,@JsonKey(required: true) String? inboxItemId,@JsonKey(required: true) String? runId,@JsonKey(required: true, fromJson: PushPayload._read_expiresAt, toJson: PushPayload._write_expiresAt) DateTime? expiresAt,@JsonKey(required: true, disallowNullValue: true, fromJson: PushPayload._read_preview, toJson: PushPayload._write_preview) PushPayloadPreview preview,@JsonKey(disallowNullValue: true, includeIfNull: false) List<PushAction>? actions
});




}
/// @nodoc
class _$PushPayloadCopyWithImpl<$Res>
    implements $PushPayloadCopyWith<$Res> {
  _$PushPayloadCopyWithImpl(this._self, this._then);

  final PushPayload _self;
  final $Res Function(PushPayload) _then;

/// Create a copy of PushPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? v = null,Object? msgId = null,Object? kind = null,Object? botId = null,Object? messageId = freezed,Object? taskId = freezed,Object? inboxItemId = freezed,Object? runId = freezed,Object? expiresAt = freezed,Object? preview = null,Object? actions = freezed,}) {
  return _then(PushPayload(
v: null == v ? _self.v : v // ignore: cast_nullable_to_non_nullable
as PushPayloadV,msgId: null == msgId ? _self.msgId : msgId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as PushPayloadKind,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,messageId: freezed == messageId ? _self.messageId : messageId // ignore: cast_nullable_to_non_nullable
as int?,taskId: freezed == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemId: freezed == inboxItemId ? _self.inboxItemId : inboxItemId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as PushPayloadPreview,actions: freezed == actions ? _self.actions : actions // ignore: cast_nullable_to_non_nullable
as List<PushAction>?,
  ));
}

}


/// Adds pattern-matching-related methods to [PushPayload].
extension PushPayloadPatterns on PushPayload {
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
