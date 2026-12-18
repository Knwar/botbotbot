// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'webhook_create.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WebhookCreate {


/// Create a copy of WebhookCreate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WebhookCreateCopyWith<WebhookCreate> get copyWith => _$WebhookCreateCopyWithImpl<WebhookCreate>(this as WebhookCreate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WebhookCreate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WebhookCreate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.deliver, _this.deliver) || other.deliver == _this.deliver)&&(identical(other.deliverChatId, _this.deliverChatId) || other.deliverChatId == _this.deliverChatId)&&(identical(other.deliverOnly, _this.deliverOnly) || other.deliverOnly == _this.deliverOnly)&&const DeepCollectionEquality().equals(other.events, _this.events)&&(identical(other.signature, _this.signature) || other.signature == _this.signature));
}


@override
int get hashCode {
  final _this = this as WebhookCreate;
  return Object.hash(runtimeType,_this.name,_this.prompt,_this.description,_this.deliver,_this.deliverChatId,_this.deliverOnly,const DeepCollectionEquality().hash(_this.events),_this.signature);
}

@override
String toString() {
  final _this = this as WebhookCreate;
  return 'WebhookCreate(name: ${_this.name}, prompt: ${_this.prompt}, description: ${_this.description}, deliver: ${_this.deliver}, deliverChatId: ${_this.deliverChatId}, deliverOnly: ${_this.deliverOnly}, events: ${_this.events}, signature: ${_this.signature})';
}


}

/// @nodoc
abstract mixin class $WebhookCreateCopyWith<$Res>  {
  factory $WebhookCreateCopyWith(WebhookCreate value, $Res Function(WebhookCreate) _then) = _$WebhookCreateCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String prompt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WebhookCreate._read_deliver, toJson: WebhookCreate._write_deliver) WebhookDeliver? deliver,@JsonKey(disallowNullValue: true, includeIfNull: false) String? deliverChatId,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? deliverOnly,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? events,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WebhookCreate._read_signature, toJson: WebhookCreate._write_signature) WebhookCreateSignature? signature
});




}
/// @nodoc
class _$WebhookCreateCopyWithImpl<$Res>
    implements $WebhookCreateCopyWith<$Res> {
  _$WebhookCreateCopyWithImpl(this._self, this._then);

  final WebhookCreate _self;
  final $Res Function(WebhookCreate) _then;

/// Create a copy of WebhookCreate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? prompt = null,Object? description = freezed,Object? deliver = freezed,Object? deliverChatId = freezed,Object? deliverOnly = freezed,Object? events = freezed,Object? signature = freezed,}) {
  return _then(WebhookCreate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,deliver: freezed == deliver ? _self.deliver : deliver // ignore: cast_nullable_to_non_nullable
as WebhookDeliver?,deliverChatId: freezed == deliverChatId ? _self.deliverChatId : deliverChatId // ignore: cast_nullable_to_non_nullable
as String?,deliverOnly: freezed == deliverOnly ? _self.deliverOnly : deliverOnly // ignore: cast_nullable_to_non_nullable
as bool?,events: freezed == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<String>?,signature: freezed == signature ? _self.signature : signature // ignore: cast_nullable_to_non_nullable
as WebhookCreateSignature?,
  ));
}

}


/// Adds pattern-matching-related methods to [WebhookCreate].
extension WebhookCreatePatterns on WebhookCreate {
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
