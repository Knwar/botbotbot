// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InboxItem {


/// Create a copy of InboxItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxItemCopyWith<InboxItem> get copyWith => _$InboxItemCopyWithImpl<InboxItem>(this as InboxItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InboxItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.runId, _this.runId) || other.runId == _this.runId)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.promptId, _this.promptId) || other.promptId == _this.promptId)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&const DeepCollectionEquality().equals(other.payload, _this.payload)&&(identical(other.risk, _this.risk) || other.risk == _this.risk)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.answerable, _this.answerable) || other.answerable == _this.answerable)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.resolvedAt, _this.resolvedAt) || other.resolvedAt == _this.resolvedAt)&&(identical(other.resolvedByDevice, _this.resolvedByDevice) || other.resolvedByDevice == _this.resolvedByDevice)&&const DeepCollectionEquality().equals(other.resolution, _this.resolution));
}


@override
int get hashCode {
  final _this = this as InboxItem;
  return Object.hash(runtimeType,_this.id,_this.botId,_this.runId,_this.sessionId,_this.kind,_this.promptId,_this.summary,const DeepCollectionEquality().hash(_this.payload),_this.risk,_this.status,_this.answerable,_this.createdAt,_this.expiresAt,_this.resolvedAt,_this.resolvedByDevice,const DeepCollectionEquality().hash(_this.resolution));
}

@override
String toString() {
  final _this = this as InboxItem;
  return 'InboxItem(id: ${_this.id}, botId: ${_this.botId}, runId: ${_this.runId}, sessionId: ${_this.sessionId}, kind: ${_this.kind}, promptId: ${_this.promptId}, summary: ${_this.summary}, payload: ${_this.payload}, risk: ${_this.risk}, status: ${_this.status}, answerable: ${_this.answerable}, createdAt: ${_this.createdAt}, expiresAt: ${_this.expiresAt}, resolvedAt: ${_this.resolvedAt}, resolvedByDevice: ${_this.resolvedByDevice}, resolution: ${_this.resolution})';
}


}

/// @nodoc
abstract mixin class $InboxItemCopyWith<$Res>  {
  factory $InboxItemCopyWith(InboxItem value, $Res Function(InboxItem) _then) = _$InboxItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true) String? runId,@JsonKey(required: true) String? sessionId,@JsonKey(required: true, disallowNullValue: true, fromJson: InboxItem._read_kind, toJson: InboxItem._write_kind) InboxItemKind kind,@JsonKey(required: true) String? promptId,@JsonKey(required: true, disallowNullValue: true) String summary,@JsonKey(required: true, disallowNullValue: true) Map<String, Object?> payload,@JsonKey(required: true, disallowNullValue: true, fromJson: InboxItem._read_risk, toJson: InboxItem._write_risk) InboxItemRisk risk,@JsonKey(required: true, disallowNullValue: true, fromJson: InboxItem._read_status, toJson: InboxItem._write_status) InboxItemStatus status,@JsonKey(required: true, disallowNullValue: true) bool answerable,@JsonKey(required: true, disallowNullValue: true, fromJson: InboxItem._read_createdAt, toJson: InboxItem._write_createdAt) DateTime createdAt,@JsonKey(required: true, fromJson: InboxItem._read_expiresAt, toJson: InboxItem._write_expiresAt) DateTime? expiresAt,@JsonKey(required: true, fromJson: InboxItem._read_resolvedAt, toJson: InboxItem._write_resolvedAt) DateTime? resolvedAt,@JsonKey(required: true) String? resolvedByDevice,@JsonKey(required: true) Map<String, Object?>? resolution
});




}
/// @nodoc
class _$InboxItemCopyWithImpl<$Res>
    implements $InboxItemCopyWith<$Res> {
  _$InboxItemCopyWithImpl(this._self, this._then);

  final InboxItem _self;
  final $Res Function(InboxItem) _then;

/// Create a copy of InboxItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? botId = null,Object? runId = freezed,Object? sessionId = freezed,Object? kind = null,Object? promptId = freezed,Object? summary = null,Object? payload = null,Object? risk = null,Object? status = null,Object? answerable = null,Object? createdAt = null,Object? expiresAt = freezed,Object? resolvedAt = freezed,Object? resolvedByDevice = freezed,Object? resolution = freezed,}) {
  return _then(InboxItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,runId: freezed == runId ? _self.runId : runId // ignore: cast_nullable_to_non_nullable
as String?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InboxItemKind,promptId: freezed == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String?,summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,risk: null == risk ? _self.risk : risk // ignore: cast_nullable_to_non_nullable
as InboxItemRisk,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InboxItemStatus,answerable: null == answerable ? _self.answerable : answerable // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,resolvedAt: freezed == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,resolvedByDevice: freezed == resolvedByDevice ? _self.resolvedByDevice : resolvedByDevice // ignore: cast_nullable_to_non_nullable
as String?,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}

}


/// Adds pattern-matching-related methods to [InboxItem].
extension InboxItemPatterns on InboxItem {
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
