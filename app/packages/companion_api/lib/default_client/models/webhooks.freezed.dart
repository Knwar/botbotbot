// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'webhooks.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Webhooks {


/// Create a copy of Webhooks
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WebhooksCopyWith<Webhooks> get copyWith => _$WebhooksCopyWithImpl<Webhooks>(this as Webhooks, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Webhooks;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Webhooks&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.publicBaseUrl, _this.publicBaseUrl) || other.publicBaseUrl == _this.publicBaseUrl)&&(identical(other.listenerPort, _this.listenerPort) || other.listenerPort == _this.listenerPort)&&const DeepCollectionEquality().equals(other.subscriptions, _this.subscriptions)&&const DeepCollectionEquality().equals(other.runs, _this.runs)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Webhooks;
  return Object.hash(runtimeType,_this.enabled,_this.botId,_this.publicBaseUrl,_this.listenerPort,const DeepCollectionEquality().hash(_this.subscriptions),const DeepCollectionEquality().hash(_this.runs),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Webhooks;
  return 'Webhooks(enabled: ${_this.enabled}, botId: ${_this.botId}, publicBaseUrl: ${_this.publicBaseUrl}, listenerPort: ${_this.listenerPort}, subscriptions: ${_this.subscriptions}, runs: ${_this.runs}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WebhooksCopyWith<$Res>  {
  factory $WebhooksCopyWith(Webhooks value, $Res Function(Webhooks) _then) = _$WebhooksCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true) String? publicBaseUrl,@JsonKey(required: true, disallowNullValue: true, fromJson: Webhooks._read_listenerPort, toJson: Webhooks._write_listenerPort) int listenerPort,@JsonKey(required: true, disallowNullValue: true) List<Webhook> subscriptions,@JsonKey(required: true, disallowNullValue: true) List<WebhookRun> runs,@JsonKey(readValue: Webhooks._extras, fromJson: Webhooks._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WebhooksCopyWithImpl<$Res>
    implements $WebhooksCopyWith<$Res> {
  _$WebhooksCopyWithImpl(this._self, this._then);

  final Webhooks _self;
  final $Res Function(Webhooks) _then;

/// Create a copy of Webhooks
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? botId = null,Object? publicBaseUrl = freezed,Object? listenerPort = null,Object? subscriptions = null,Object? runs = null,Object? additionalProperties = null,}) {
  return _then(Webhooks(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,publicBaseUrl: freezed == publicBaseUrl ? _self.publicBaseUrl : publicBaseUrl // ignore: cast_nullable_to_non_nullable
as String?,listenerPort: null == listenerPort ? _self.listenerPort : listenerPort // ignore: cast_nullable_to_non_nullable
as int,subscriptions: null == subscriptions ? _self.subscriptions : subscriptions // ignore: cast_nullable_to_non_nullable
as List<Webhook>,runs: null == runs ? _self.runs : runs // ignore: cast_nullable_to_non_nullable
as List<WebhookRun>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Webhooks].
extension WebhooksPatterns on Webhooks {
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
