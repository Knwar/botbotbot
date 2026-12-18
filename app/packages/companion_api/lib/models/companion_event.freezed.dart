// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'companion_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
CompanionEvent _$CompanionEventFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'run.stopped':
          return CompanionRunEvent.fromJson(
            json
          );
                case 'inbox.changed':
          return CompanionInboxEvent.fromJson(
            json
          );
                case 'message.created':
          return CompanionMessageEvent.fromJson(
            json
          );
                case 'device.revoked':
          return CompanionDeviceEvent.fromJson(
            json
          );
                case 'task.run':
          return CompanionTaskEvent.fromJson(
            json
          );
                case 'room.changed':
          return CompanionRoomEvent.fromJson(
            json
          );
                case 'appearance.changed':
          return CompanionAppearanceEvent.fromJson(
            json
          );
                case 'pairing.changed':
          return CompanionPairingEvent.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'CompanionEvent',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$CompanionEvent {

 int get seq; String? get botId; String? get runId; DateTime get at;
/// Create a copy of CompanionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionEventCopyWith<CompanionEvent> get copyWith => _$CompanionEventCopyWithImpl<CompanionEvent>(this as CompanionEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CompanionEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at);
}

@override
String toString() {
  final _this = this as CompanionEvent;
  return 'CompanionEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at})';
}


}

/// @nodoc
abstract mixin class $CompanionEventCopyWith<$Res>  {
  factory $CompanionEventCopyWith(CompanionEvent value, $Res Function(CompanionEvent) _then) = _$CompanionEventCopyWithImpl;
@useResult
$Res call({
 int seq, String? botId, String? runId, DateTime at
});




}
/// @nodoc
class _$CompanionEventCopyWithImpl<$Res>
    implements $CompanionEventCopyWith<$Res> {
  _$CompanionEventCopyWithImpl(this._self, this._then);

  final CompanionEvent _self;
  final $Res Function(CompanionEvent) _then;

/// Create a copy of CompanionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,}) {
  return _then(_self.copyWith(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionEvent].
extension CompanionEventPatterns on CompanionEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CompanionRunEvent value)?  asCompanionRunEvent,TResult Function( CompanionInboxEvent value)?  asCompanionInboxEvent,TResult Function( CompanionMessageEvent value)?  asCompanionMessageEvent,TResult Function( CompanionDeviceEvent value)?  asCompanionDeviceEvent,TResult Function( CompanionTaskEvent value)?  asCompanionTaskEvent,TResult Function( CompanionRoomEvent value)?  asCompanionRoomEvent,TResult Function( CompanionAppearanceEvent value)?  asCompanionAppearanceEvent,TResult Function( CompanionPairingEvent value)?  asCompanionPairingEvent,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CompanionRunEvent() when asCompanionRunEvent != null:
return asCompanionRunEvent(_that);case CompanionInboxEvent() when asCompanionInboxEvent != null:
return asCompanionInboxEvent(_that);case CompanionMessageEvent() when asCompanionMessageEvent != null:
return asCompanionMessageEvent(_that);case CompanionDeviceEvent() when asCompanionDeviceEvent != null:
return asCompanionDeviceEvent(_that);case CompanionTaskEvent() when asCompanionTaskEvent != null:
return asCompanionTaskEvent(_that);case CompanionRoomEvent() when asCompanionRoomEvent != null:
return asCompanionRoomEvent(_that);case CompanionAppearanceEvent() when asCompanionAppearanceEvent != null:
return asCompanionAppearanceEvent(_that);case CompanionPairingEvent() when asCompanionPairingEvent != null:
return asCompanionPairingEvent(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CompanionRunEvent value)  asCompanionRunEvent,required TResult Function( CompanionInboxEvent value)  asCompanionInboxEvent,required TResult Function( CompanionMessageEvent value)  asCompanionMessageEvent,required TResult Function( CompanionDeviceEvent value)  asCompanionDeviceEvent,required TResult Function( CompanionTaskEvent value)  asCompanionTaskEvent,required TResult Function( CompanionRoomEvent value)  asCompanionRoomEvent,required TResult Function( CompanionAppearanceEvent value)  asCompanionAppearanceEvent,required TResult Function( CompanionPairingEvent value)  asCompanionPairingEvent,}){
final _that = this;
switch (_that) {
case CompanionRunEvent():
return asCompanionRunEvent(_that);case CompanionInboxEvent():
return asCompanionInboxEvent(_that);case CompanionMessageEvent():
return asCompanionMessageEvent(_that);case CompanionDeviceEvent():
return asCompanionDeviceEvent(_that);case CompanionTaskEvent():
return asCompanionTaskEvent(_that);case CompanionRoomEvent():
return asCompanionRoomEvent(_that);case CompanionAppearanceEvent():
return asCompanionAppearanceEvent(_that);case CompanionPairingEvent():
return asCompanionPairingEvent(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CompanionRunEvent value)?  asCompanionRunEvent,TResult? Function( CompanionInboxEvent value)?  asCompanionInboxEvent,TResult? Function( CompanionMessageEvent value)?  asCompanionMessageEvent,TResult? Function( CompanionDeviceEvent value)?  asCompanionDeviceEvent,TResult? Function( CompanionTaskEvent value)?  asCompanionTaskEvent,TResult? Function( CompanionRoomEvent value)?  asCompanionRoomEvent,TResult? Function( CompanionAppearanceEvent value)?  asCompanionAppearanceEvent,TResult? Function( CompanionPairingEvent value)?  asCompanionPairingEvent,}){
final _that = this;
switch (_that) {
case CompanionRunEvent() when asCompanionRunEvent != null:
return asCompanionRunEvent(_that);case CompanionInboxEvent() when asCompanionInboxEvent != null:
return asCompanionInboxEvent(_that);case CompanionMessageEvent() when asCompanionMessageEvent != null:
return asCompanionMessageEvent(_that);case CompanionDeviceEvent() when asCompanionDeviceEvent != null:
return asCompanionDeviceEvent(_that);case CompanionTaskEvent() when asCompanionTaskEvent != null:
return asCompanionTaskEvent(_that);case CompanionRoomEvent() when asCompanionRoomEvent != null:
return asCompanionRoomEvent(_that);case CompanionAppearanceEvent() when asCompanionAppearanceEvent != null:
return asCompanionAppearanceEvent(_that);case CompanionPairingEvent() when asCompanionPairingEvent != null:
return asCompanionPairingEvent(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int seq,  CompanionRunEventKind kind,  String? botId,  String? runId,  DateTime at,  String? reason)?  asCompanionRunEvent,TResult Function( int seq,  CompanionInboxEventKind kind,  String? botId,  String? runId,  DateTime at,  String itemId,  String? status)?  asCompanionInboxEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  int messageId)?  asCompanionMessageEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String deviceId)?  asCompanionDeviceEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String taskId,  CompanionTaskEventStatus status,  String? sessionId)?  asCompanionTaskEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String? roomId)?  asCompanionRoomEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String? sessionId)?  asCompanionAppearanceEvent,TResult Function( int seq,  String? botId,  String? runId,  DateTime at)?  asCompanionPairingEvent,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CompanionRunEvent() when asCompanionRunEvent != null:
return asCompanionRunEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.reason);case CompanionInboxEvent() when asCompanionInboxEvent != null:
return asCompanionInboxEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.itemId,_that.status);case CompanionMessageEvent() when asCompanionMessageEvent != null:
return asCompanionMessageEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.messageId);case CompanionDeviceEvent() when asCompanionDeviceEvent != null:
return asCompanionDeviceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.deviceId);case CompanionTaskEvent() when asCompanionTaskEvent != null:
return asCompanionTaskEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.taskId,_that.status,_that.sessionId);case CompanionRoomEvent() when asCompanionRoomEvent != null:
return asCompanionRoomEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.roomId);case CompanionAppearanceEvent() when asCompanionAppearanceEvent != null:
return asCompanionAppearanceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.sessionId);case CompanionPairingEvent() when asCompanionPairingEvent != null:
return asCompanionPairingEvent(_that.seq,_that.botId,_that.runId,_that.at);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int seq,  CompanionRunEventKind kind,  String? botId,  String? runId,  DateTime at,  String? reason)  asCompanionRunEvent,required TResult Function( int seq,  CompanionInboxEventKind kind,  String? botId,  String? runId,  DateTime at,  String itemId,  String? status)  asCompanionInboxEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  int messageId)  asCompanionMessageEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String deviceId)  asCompanionDeviceEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String taskId,  CompanionTaskEventStatus status,  String? sessionId)  asCompanionTaskEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String? roomId)  asCompanionRoomEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at,  String? sessionId)  asCompanionAppearanceEvent,required TResult Function( int seq,  String? botId,  String? runId,  DateTime at)  asCompanionPairingEvent,}) {final _that = this;
switch (_that) {
case CompanionRunEvent():
return asCompanionRunEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.reason);case CompanionInboxEvent():
return asCompanionInboxEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.itemId,_that.status);case CompanionMessageEvent():
return asCompanionMessageEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.messageId);case CompanionDeviceEvent():
return asCompanionDeviceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.deviceId);case CompanionTaskEvent():
return asCompanionTaskEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.taskId,_that.status,_that.sessionId);case CompanionRoomEvent():
return asCompanionRoomEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.roomId);case CompanionAppearanceEvent():
return asCompanionAppearanceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.sessionId);case CompanionPairingEvent():
return asCompanionPairingEvent(_that.seq,_that.botId,_that.runId,_that.at);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int seq,  CompanionRunEventKind kind,  String? botId,  String? runId,  DateTime at,  String? reason)?  asCompanionRunEvent,TResult? Function( int seq,  CompanionInboxEventKind kind,  String? botId,  String? runId,  DateTime at,  String itemId,  String? status)?  asCompanionInboxEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at,  int messageId)?  asCompanionMessageEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at,  String deviceId)?  asCompanionDeviceEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at,  String taskId,  CompanionTaskEventStatus status,  String? sessionId)?  asCompanionTaskEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at,  String? roomId)?  asCompanionRoomEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at,  String? sessionId)?  asCompanionAppearanceEvent,TResult? Function( int seq,  String? botId,  String? runId,  DateTime at)?  asCompanionPairingEvent,}) {final _that = this;
switch (_that) {
case CompanionRunEvent() when asCompanionRunEvent != null:
return asCompanionRunEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.reason);case CompanionInboxEvent() when asCompanionInboxEvent != null:
return asCompanionInboxEvent(_that.seq,_that.kind,_that.botId,_that.runId,_that.at,_that.itemId,_that.status);case CompanionMessageEvent() when asCompanionMessageEvent != null:
return asCompanionMessageEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.messageId);case CompanionDeviceEvent() when asCompanionDeviceEvent != null:
return asCompanionDeviceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.deviceId);case CompanionTaskEvent() when asCompanionTaskEvent != null:
return asCompanionTaskEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.taskId,_that.status,_that.sessionId);case CompanionRoomEvent() when asCompanionRoomEvent != null:
return asCompanionRoomEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.roomId);case CompanionAppearanceEvent() when asCompanionAppearanceEvent != null:
return asCompanionAppearanceEvent(_that.seq,_that.botId,_that.runId,_that.at,_that.sessionId);case CompanionPairingEvent() when asCompanionPairingEvent != null:
return asCompanionPairingEvent(_that.seq,_that.botId,_that.runId,_that.at);case _:
  return null;

}
}

}









/// @nodoc
mixin _$CompanionRunEvent {


/// Create a copy of CompanionRunEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionRunEventCopyWith<CompanionRunEvent> get copyWith => _$CompanionRunEventCopyWithImpl<CompanionRunEvent>(this as CompanionRunEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionRunEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionRunEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionRunEvent;
  return Object.hash(runtimeType,_this.seq,_this.kind,_this.botId,_this.runId,_this.at,_this.reason,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionRunEvent;
  return 'CompanionRunEvent(seq: ${_this.seq}, kind: ${_this.kind}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, reason: ${_this.reason}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionRunEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionRunEventCopyWith(CompanionRunEvent value, $Res Function(CompanionRunEvent) _then) = _$CompanionRunEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionRunEvent._read_seq, toJson: CompanionRunEvent._write_seq) int seq,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionRunEvent._read_kind, toJson: CompanionRunEvent._write_kind) CompanionRunEventKind kind,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionRunEvent._read_at, toJson: CompanionRunEvent._write_at) DateTime at,@JsonKey(disallowNullValue: true, includeIfNull: false) String? reason,@JsonKey(readValue: CompanionRunEvent._extras, fromJson: CompanionRunEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionRunEventCopyWithImpl<$Res>
    implements $CompanionRunEventCopyWith<$Res> {
  _$CompanionRunEventCopyWithImpl(this._self, this._then);

  final CompanionRunEvent _self;
  final $Res Function(CompanionRunEvent) _then;

/// Create a copy of CompanionRunEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? kind = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? reason = freezed,Object? additionalProperties = null,}) {
  return _then(CompanionRunEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CompanionRunEventKind,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionRunEvent].
extension CompanionRunEventPatterns on CompanionRunEvent {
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

/// @nodoc
mixin _$CompanionInboxEvent {


/// Create a copy of CompanionInboxEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionInboxEventCopyWith<CompanionInboxEvent> get copyWith => _$CompanionInboxEventCopyWithImpl<CompanionInboxEvent>(this as CompanionInboxEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionInboxEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionInboxEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionInboxEvent;
  return Object.hash(runtimeType,_this.seq,_this.kind,_this.botId,_this.runId,_this.at,_this.itemId,_this.status,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionInboxEvent;
  return 'CompanionInboxEvent(seq: ${_this.seq}, kind: ${_this.kind}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, itemId: ${_this.itemId}, status: ${_this.status}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionInboxEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionInboxEventCopyWith(CompanionInboxEvent value, $Res Function(CompanionInboxEvent) _then) = _$CompanionInboxEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionInboxEvent._read_seq, toJson: CompanionInboxEvent._write_seq) int seq,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionInboxEvent._read_kind, toJson: CompanionInboxEvent._write_kind) CompanionInboxEventKind kind,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionInboxEvent._read_at, toJson: CompanionInboxEvent._write_at) DateTime at,@JsonKey(required: true, disallowNullValue: true) String itemId,@JsonKey(disallowNullValue: true, includeIfNull: false) String? status,@JsonKey(readValue: CompanionInboxEvent._extras, fromJson: CompanionInboxEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionInboxEventCopyWithImpl<$Res>
    implements $CompanionInboxEventCopyWith<$Res> {
  _$CompanionInboxEventCopyWithImpl(this._self, this._then);

  final CompanionInboxEvent _self;
  final $Res Function(CompanionInboxEvent) _then;

/// Create a copy of CompanionInboxEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? kind = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? itemId = null,Object? status = freezed,Object? additionalProperties = null,}) {
  return _then(CompanionInboxEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CompanionInboxEventKind,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionInboxEvent].
extension CompanionInboxEventPatterns on CompanionInboxEvent {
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

/// @nodoc
mixin _$CompanionMessageEvent {


/// Create a copy of CompanionMessageEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionMessageEventCopyWith<CompanionMessageEvent> get copyWith => _$CompanionMessageEventCopyWithImpl<CompanionMessageEvent>(this as CompanionMessageEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionMessageEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionMessageEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.messageId, _this.messageId) || other.messageId == _this.messageId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionMessageEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,_this.messageId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionMessageEvent;
  return 'CompanionMessageEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, messageId: ${_this.messageId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionMessageEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionMessageEventCopyWith(CompanionMessageEvent value, $Res Function(CompanionMessageEvent) _then) = _$CompanionMessageEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionMessageEvent._read_seq, toJson: CompanionMessageEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionMessageEvent._read_at, toJson: CompanionMessageEvent._write_at) DateTime at,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionMessageEvent._read_messageId, toJson: CompanionMessageEvent._write_messageId) int messageId,@JsonKey(readValue: CompanionMessageEvent._extras, fromJson: CompanionMessageEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionMessageEventCopyWithImpl<$Res>
    implements $CompanionMessageEventCopyWith<$Res> {
  _$CompanionMessageEventCopyWithImpl(this._self, this._then);

  final CompanionMessageEvent _self;
  final $Res Function(CompanionMessageEvent) _then;

/// Create a copy of CompanionMessageEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? messageId = null,Object? additionalProperties = null,}) {
  return _then(CompanionMessageEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,messageId: null == messageId ? _self.messageId : messageId // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionMessageEvent].
extension CompanionMessageEventPatterns on CompanionMessageEvent {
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

/// @nodoc
mixin _$CompanionDeviceEvent {


/// Create a copy of CompanionDeviceEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionDeviceEventCopyWith<CompanionDeviceEvent> get copyWith => _$CompanionDeviceEventCopyWithImpl<CompanionDeviceEvent>(this as CompanionDeviceEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionDeviceEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionDeviceEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.deviceId, _this.deviceId) || other.deviceId == _this.deviceId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionDeviceEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,_this.deviceId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionDeviceEvent;
  return 'CompanionDeviceEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, deviceId: ${_this.deviceId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionDeviceEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionDeviceEventCopyWith(CompanionDeviceEvent value, $Res Function(CompanionDeviceEvent) _then) = _$CompanionDeviceEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionDeviceEvent._read_seq, toJson: CompanionDeviceEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionDeviceEvent._read_at, toJson: CompanionDeviceEvent._write_at) DateTime at,@JsonKey(required: true, disallowNullValue: true) String deviceId,@JsonKey(readValue: CompanionDeviceEvent._extras, fromJson: CompanionDeviceEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionDeviceEventCopyWithImpl<$Res>
    implements $CompanionDeviceEventCopyWith<$Res> {
  _$CompanionDeviceEventCopyWithImpl(this._self, this._then);

  final CompanionDeviceEvent _self;
  final $Res Function(CompanionDeviceEvent) _then;

/// Create a copy of CompanionDeviceEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? deviceId = null,Object? additionalProperties = null,}) {
  return _then(CompanionDeviceEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionDeviceEvent].
extension CompanionDeviceEventPatterns on CompanionDeviceEvent {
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

/// @nodoc
mixin _$CompanionTaskEvent {


/// Create a copy of CompanionTaskEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionTaskEventCopyWith<CompanionTaskEvent> get copyWith => _$CompanionTaskEventCopyWithImpl<CompanionTaskEvent>(this as CompanionTaskEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionTaskEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionTaskEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionTaskEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,_this.taskId,_this.status,_this.sessionId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionTaskEvent;
  return 'CompanionTaskEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, taskId: ${_this.taskId}, status: ${_this.status}, sessionId: ${_this.sessionId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionTaskEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionTaskEventCopyWith(CompanionTaskEvent value, $Res Function(CompanionTaskEvent) _then) = _$CompanionTaskEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionTaskEvent._read_seq, toJson: CompanionTaskEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionTaskEvent._read_at, toJson: CompanionTaskEvent._write_at) DateTime at,@JsonKey(required: true, disallowNullValue: true) String taskId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionTaskEvent._read_status, toJson: CompanionTaskEvent._write_status) CompanionTaskEventStatus status,@JsonKey(disallowNullValue: true, includeIfNull: false) String? sessionId,@JsonKey(readValue: CompanionTaskEvent._extras, fromJson: CompanionTaskEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionTaskEventCopyWithImpl<$Res>
    implements $CompanionTaskEventCopyWith<$Res> {
  _$CompanionTaskEventCopyWithImpl(this._self, this._then);

  final CompanionTaskEvent _self;
  final $Res Function(CompanionTaskEvent) _then;

/// Create a copy of CompanionTaskEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? taskId = null,Object? status = null,Object? sessionId = freezed,Object? additionalProperties = null,}) {
  return _then(CompanionTaskEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CompanionTaskEventStatus,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionTaskEvent].
extension CompanionTaskEventPatterns on CompanionTaskEvent {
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

/// @nodoc
mixin _$CompanionRoomEvent {


/// Create a copy of CompanionRoomEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionRoomEventCopyWith<CompanionRoomEvent> get copyWith => _$CompanionRoomEventCopyWithImpl<CompanionRoomEvent>(this as CompanionRoomEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionRoomEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionRoomEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.roomId, _this.roomId) || other.roomId == _this.roomId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionRoomEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,_this.roomId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionRoomEvent;
  return 'CompanionRoomEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, roomId: ${_this.roomId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionRoomEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionRoomEventCopyWith(CompanionRoomEvent value, $Res Function(CompanionRoomEvent) _then) = _$CompanionRoomEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionRoomEvent._read_seq, toJson: CompanionRoomEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionRoomEvent._read_at, toJson: CompanionRoomEvent._write_at) DateTime at,@JsonKey(required: true) String? roomId,@JsonKey(readValue: CompanionRoomEvent._extras, fromJson: CompanionRoomEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionRoomEventCopyWithImpl<$Res>
    implements $CompanionRoomEventCopyWith<$Res> {
  _$CompanionRoomEventCopyWithImpl(this._self, this._then);

  final CompanionRoomEvent _self;
  final $Res Function(CompanionRoomEvent) _then;

/// Create a copy of CompanionRoomEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? roomId = freezed,Object? additionalProperties = null,}) {
  return _then(CompanionRoomEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,roomId: freezed == roomId ? _self.roomId : roomId // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionRoomEvent].
extension CompanionRoomEventPatterns on CompanionRoomEvent {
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

/// @nodoc
mixin _$CompanionAppearanceEvent {


/// Create a copy of CompanionAppearanceEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionAppearanceEventCopyWith<CompanionAppearanceEvent> get copyWith => _$CompanionAppearanceEventCopyWithImpl<CompanionAppearanceEvent>(this as CompanionAppearanceEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionAppearanceEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionAppearanceEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionAppearanceEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,_this.sessionId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionAppearanceEvent;
  return 'CompanionAppearanceEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, sessionId: ${_this.sessionId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionAppearanceEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionAppearanceEventCopyWith(CompanionAppearanceEvent value, $Res Function(CompanionAppearanceEvent) _then) = _$CompanionAppearanceEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionAppearanceEvent._read_seq, toJson: CompanionAppearanceEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionAppearanceEvent._read_at, toJson: CompanionAppearanceEvent._write_at) DateTime at,@JsonKey(required: true) String? sessionId,@JsonKey(readValue: CompanionAppearanceEvent._extras, fromJson: CompanionAppearanceEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionAppearanceEventCopyWithImpl<$Res>
    implements $CompanionAppearanceEventCopyWith<$Res> {
  _$CompanionAppearanceEventCopyWithImpl(this._self, this._then);

  final CompanionAppearanceEvent _self;
  final $Res Function(CompanionAppearanceEvent) _then;

/// Create a copy of CompanionAppearanceEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? sessionId = freezed,Object? additionalProperties = null,}) {
  return _then(CompanionAppearanceEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionAppearanceEvent].
extension CompanionAppearanceEventPatterns on CompanionAppearanceEvent {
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

/// @nodoc
mixin _$CompanionPairingEvent {


/// Create a copy of CompanionPairingEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanionPairingEventCopyWith<CompanionPairingEvent> get copyWith => _$CompanionPairingEventCopyWithImpl<CompanionPairingEvent>(this as CompanionPairingEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompanionPairingEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanionPairingEvent&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.at, _this.at) || other.at == _this.at)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CompanionPairingEvent;
  return Object.hash(runtimeType,_this.seq,_this.botId,_this.runId,_this.at,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CompanionPairingEvent;
  return 'CompanionPairingEvent(seq: ${_this.seq}, botId: ${_this.botId}, runId: ${_this.runId}, at: ${_this.at}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CompanionPairingEventCopyWith<$Res> implements $CompanionEventCopyWith<$Res> {
  factory $CompanionPairingEventCopyWith(CompanionPairingEvent value, $Res Function(CompanionPairingEvent) _then) = _$CompanionPairingEventCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionPairingEvent._read_seq, toJson: CompanionPairingEvent._write_seq) int seq,@JsonKey(required: true) String? botId,@JsonKey(required: true) String? runId,@JsonKey(required: true, disallowNullValue: true, fromJson: CompanionPairingEvent._read_at, toJson: CompanionPairingEvent._write_at) DateTime at,@JsonKey(readValue: CompanionPairingEvent._extras, fromJson: CompanionPairingEvent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CompanionPairingEventCopyWithImpl<$Res>
    implements $CompanionPairingEventCopyWith<$Res> {
  _$CompanionPairingEventCopyWithImpl(this._self, this._then);

  final CompanionPairingEvent _self;
  final $Res Function(CompanionPairingEvent) _then;

/// Create a copy of CompanionPairingEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seq = null,Object? botId = freezed,Object? runId = freezed,Object? at = null,Object? additionalProperties = null,}) {
  return _then(CompanionPairingEvent(
seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,botId: freezed == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String?,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanionPairingEvent].
extension CompanionPairingEventPatterns on CompanionPairingEvent {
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
