// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'webhook_run.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WebhookRun {


/// Create a copy of WebhookRun
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WebhookRunCopyWith<WebhookRun> get copyWith => _$WebhookRunCopyWithImpl<WebhookRun>(this as WebhookRun, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WebhookRun;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WebhookRun&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.route, _this.route) || other.route == _this.route)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.endedAt, _this.endedAt) || other.endedAt == _this.endedAt)&&(identical(other.preview, _this.preview) || other.preview == _this.preview)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WebhookRun;
  return Object.hash(runtimeType,_this.botId,_this.route,_this.sessionId,_this.title,_this.startedAt,_this.endedAt,_this.preview,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WebhookRun;
  return 'WebhookRun(botId: ${_this.botId}, route: ${_this.route}, sessionId: ${_this.sessionId}, title: ${_this.title}, startedAt: ${_this.startedAt}, endedAt: ${_this.endedAt}, preview: ${_this.preview}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WebhookRunCopyWith<$Res>  {
  factory $WebhookRunCopyWith(WebhookRun value, $Res Function(WebhookRun) _then) = _$WebhookRunCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true, disallowNullValue: true) String route,@JsonKey(required: true, disallowNullValue: true) String sessionId,@JsonKey(required: true) String? title,@JsonKey(required: true, disallowNullValue: true, fromJson: WebhookRun._read_startedAt, toJson: WebhookRun._write_startedAt) DateTime startedAt,@JsonKey(required: true, fromJson: WebhookRun._read_endedAt, toJson: WebhookRun._write_endedAt) DateTime? endedAt,@JsonKey(required: true) String? preview,@JsonKey(readValue: WebhookRun._extras, fromJson: WebhookRun._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WebhookRunCopyWithImpl<$Res>
    implements $WebhookRunCopyWith<$Res> {
  _$WebhookRunCopyWithImpl(this._self, this._then);

  final WebhookRun _self;
  final $Res Function(WebhookRun) _then;

/// Create a copy of WebhookRun
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? botId = null,Object? route = null,Object? sessionId = null,Object? title = freezed,Object? startedAt = null,Object? endedAt = freezed,Object? preview = freezed,Object? additionalProperties = null,}) {
  return _then(WebhookRun(
botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,route: null == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,preview: freezed == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [WebhookRun].
extension WebhookRunPatterns on WebhookRun {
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
