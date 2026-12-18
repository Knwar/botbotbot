// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'webhook.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Webhook {


/// Create a copy of Webhook
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WebhookCopyWith<Webhook> get copyWith => _$WebhookCopyWithImpl<Webhook>(this as Webhook, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Webhook;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Webhook&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.deliver, _this.deliver) || other.deliver == _this.deliver)&&(identical(other.deliverOnly, _this.deliverOnly) || other.deliverOnly == _this.deliverOnly)&&const DeepCollectionEquality().equals(other.events, _this.events)&&(identical(other.signature, _this.signature) || other.signature == _this.signature)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.secretSet, _this.secretSet) || other.secretSet == _this.secretSet)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.lastRunAt, _this.lastRunAt) || other.lastRunAt == _this.lastRunAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Webhook;
  return Object.hash(runtimeType,_this.name,_this.description,_this.prompt,_this.deliver,_this.deliverOnly,const DeepCollectionEquality().hash(_this.events),_this.signature,_this.createdAt,_this.enabled,_this.secretSet,_this.path,_this.url,_this.botId,_this.lastRunAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Webhook;
  return 'Webhook(name: ${_this.name}, description: ${_this.description}, prompt: ${_this.prompt}, deliver: ${_this.deliver}, deliverOnly: ${_this.deliverOnly}, events: ${_this.events}, signature: ${_this.signature}, createdAt: ${_this.createdAt}, enabled: ${_this.enabled}, secretSet: ${_this.secretSet}, path: ${_this.path}, url: ${_this.url}, botId: ${_this.botId}, lastRunAt: ${_this.lastRunAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WebhookCopyWith<$Res>  {
  factory $WebhookCopyWith(Webhook value, $Res Function(Webhook) _then) = _$WebhookCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true) String prompt,@JsonKey(required: true, disallowNullValue: true) String deliver,@JsonKey(required: true, disallowNullValue: true) bool deliverOnly,@JsonKey(required: true, disallowNullValue: true) List<String> events,@JsonKey(required: true) String? signature,@JsonKey(required: true, fromJson: Webhook._read_createdAt, toJson: Webhook._write_createdAt) DateTime? createdAt,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true) bool secretSet,@JsonKey(required: true, disallowNullValue: true) String path,@JsonKey(required: true) String? url,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true, fromJson: Webhook._read_lastRunAt, toJson: Webhook._write_lastRunAt) DateTime? lastRunAt,@JsonKey(readValue: Webhook._extras, fromJson: Webhook._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WebhookCopyWithImpl<$Res>
    implements $WebhookCopyWith<$Res> {
  _$WebhookCopyWithImpl(this._self, this._then);

  final Webhook _self;
  final $Res Function(Webhook) _then;

/// Create a copy of Webhook
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? description = null,Object? prompt = null,Object? deliver = null,Object? deliverOnly = null,Object? events = null,Object? signature = freezed,Object? createdAt = freezed,Object? enabled = null,Object? secretSet = null,Object? path = null,Object? url = freezed,Object? botId = null,Object? lastRunAt = freezed,Object? additionalProperties = null,}) {
  return _then(Webhook(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,deliver: null == deliver ? _self.deliver : deliver // ignore: cast_nullable_to_non_nullable
as String,deliverOnly: null == deliverOnly ? _self.deliverOnly : deliverOnly // ignore: cast_nullable_to_non_nullable
as bool,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<String>,signature: freezed == signature ? _self.signature : signature // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,secretSet: null == secretSet ? _self.secretSet : secretSet // ignore: cast_nullable_to_non_nullable
as bool,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,lastRunAt: freezed == lastRunAt ? _self.lastRunAt : lastRunAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Webhook].
extension WebhookPatterns on Webhook {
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
