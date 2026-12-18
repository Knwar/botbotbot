// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'webhook_created.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WebhookCreated {


/// Create a copy of WebhookCreated
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WebhookCreatedCopyWith<WebhookCreated> get copyWith => _$WebhookCreatedCopyWithImpl<WebhookCreated>(this as WebhookCreated, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WebhookCreated;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WebhookCreated&&(identical(other.webhook, _this.webhook) || other.webhook == _this.webhook)&&(identical(other.secret, _this.secret) || other.secret == _this.secret)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WebhookCreated;
  return Object.hash(runtimeType,_this.webhook,_this.secret,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WebhookCreated;
  return 'WebhookCreated(webhook: ${_this.webhook}, secret: ${_this.secret}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WebhookCreatedCopyWith<$Res>  {
  factory $WebhookCreatedCopyWith(WebhookCreated value, $Res Function(WebhookCreated) _then) = _$WebhookCreatedCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) Webhook webhook,@JsonKey(required: true, disallowNullValue: true) String secret,@JsonKey(readValue: WebhookCreated._extras, fromJson: WebhookCreated._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$WebhookCopyWith<$Res> get webhook;

}
/// @nodoc
class _$WebhookCreatedCopyWithImpl<$Res>
    implements $WebhookCreatedCopyWith<$Res> {
  _$WebhookCreatedCopyWithImpl(this._self, this._then);

  final WebhookCreated _self;
  final $Res Function(WebhookCreated) _then;

/// Create a copy of WebhookCreated
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? webhook = null,Object? secret = null,Object? additionalProperties = null,}) {
  return _then(WebhookCreated(
webhook: null == webhook ? _self.webhook : webhook // ignore: cast_nullable_to_non_nullable
as Webhook,secret: null == secret ? _self.secret : secret // ignore: cast_nullable_to_non_nullable
as String,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of WebhookCreated
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WebhookCopyWith<$Res> get webhook {
  
  return $WebhookCopyWith<$Res>(_self.webhook, (value) {
    return _then(_self.copyWith(webhook: value));
  });
}
}


/// Adds pattern-matching-related methods to [WebhookCreated].
extension WebhookCreatedPatterns on WebhookCreated {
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
